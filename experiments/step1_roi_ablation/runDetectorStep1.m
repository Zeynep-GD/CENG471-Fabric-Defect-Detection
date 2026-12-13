function result = runDetectorStep1(raw, method, detRoiMode, cfg, roiCfg, fabricRef)
%RUNDETECTORSTEP1 Isolated Step 1 detector adapter without modifying src/.
% Preserves existing preprocessing, feature extraction, scoring formulas,
% and postprocessing while allowing clean replacement (never double-stacking)
% of the ROI policy and reference statistics.
%
% Inputs:
%   raw        - Grayscale image matrix read from disk.
%   method     - 'baseline', 'gabor', 'glcm', or 'improved'.
%   detRoiMode - 'original' or 'edge_connected'.
%   cfg        - Local copy of defaultConfig() struct.
%   roiCfg     - Config struct from defaultStep1ROIConfig().
%   fabricRef  - Single-fabric struct from calibrateStep1 (empty for baseline).

method = char(string(method));
detRoiMode = char(string(detRoiMode));
imageSize = [size(raw, 1), size(raw, 2)];

tStart = tic;
I = preprocessImage(raw, cfg);

% Determine the exact single ROI policy active during detection.
[effectiveROI, roiInfo] = resolveDetectionROI(I, method, detRoiMode, cfg, roiCfg);

switch method
    case 'baseline'
        [rawMaskFull, score] = detectBaseline(I, cfg);
        rawMask = rawMaskFull & effectiveROI;
        mask = postprocessMask(rawMaskFull, cfg) & effectiveROI;

    case 'improved'
        % Mirror improvedScore.m exactly: filter only retained columns.
        cols = find(effectiveROI(1, :));
        score = zeros(imageSize);
        if ~isempty(cols)
            J = I(:, cols);
            sig = cfg.improved.sigmaPx;
            resp = abs(imgaussfilt(J, sig(1), 'Padding', 'symmetric') - ...
                imgaussfilt(J, sig(2), 'Padding', 'symmetric'));
            score(:, cols) = resp;
        end
        rawMask = (score > fabricRef.model.threshold) & effectiveROI;
        mask = postprocessMask(rawMask, cfg);
        % In original detectImproved + runDetection, postprocessMask runs on
        % rawMask without a second ROI crop; track true effective mask here.
        if strcmp(detRoiMode, 'edge_connected')
            mask = mask & effectiveROI;
        end

    case 'gabor'
        % Preserve extractGaborFeatures(I, cfg) on full I (Section 10.4).
        features = extractGaborFeatures(I, cfg);
        texture = struct('mean', fabricRef.model.mean, 'std', fabricRef.model.std);
        score = gaborAnomalyScore(features, texture, cfg.gabor.scoreAggregation);
        rawMask = (score > fabricRef.model.threshold) & effectiveROI;
        mask = postprocessMask(rawMask, cfg) & effectiveROI;

    case 'glcm'
        % Preserve extractGLCMFeatures(I, cfg) and window acceptance logic.
        [features, starts] = extractGLCMFeatures(I, cfg);
        center = reshape(double(fabricRef.model.mean), 1, 1, 4);
        scaleFloor = fabricRef.model.scaleFloor;
        scale = reshape(max(double(fabricRef.model.std), scaleFloor), 1, 1, 4);
        Z = abs(features - center) ./ scale;
        windowScores = sqrt(mean(Z .^ 2, 3));

        w = double(cfg.glcm.windowSizePx);
        score = zeros(imageSize);
        inside = true(numel(starts.rowStarts), numel(starts.colStarts));
        if ~all(effectiveROI(:))
            excluded = integralImage(double(~effectiveROI));
            rStarts = starts.rowStarts;
            cStarts = starts.colStarts;
            inside = (excluded(rStarts + w, cStarts + w) ...
                - excluded(rStarts, cStarts + w) ...
                - excluded(rStarts + w, cStarts) ...
                + excluded(rStarts, cStarts)) == 0;
        end

        for c = 1:numel(starts.colStarts)
            cols = starts.colStarts(c) + (0:w - 1);
            for r = 1:numel(starts.rowStarts)
                if inside(r, c)
                    rows = starts.rowStarts(r) + (0:w - 1);
                    score(rows, cols) = max(score(rows, cols), windowScores(r, c));
                end
            end
        end

        % For GLCM, effective ROI is the union of accepted windows inside ROI.
        if ~all(effectiveROI(:))
            windowSupport = false(imageSize);
            for c = 1:numel(starts.colStarts)
                cols = starts.colStarts(c) + (0:w - 1);
                for r = 1:numel(starts.rowStarts)
                    if inside(r, c)
                        rows = starts.rowStarts(r) + (0:w - 1);
                        windowSupport(rows, cols) = true;
                    end
                end
            end
            effectiveROI = effectiveROI & windowSupport;
        end

        rawMask = (score > fabricRef.model.threshold) & effectiveROI;
        mask = postprocessMask(rawMask, cfg) & effectiveROI;

    otherwise
        error('runDetectorStep1:InvalidMethod', 'Unsupported method: %s', method);
end

stats = analyzeDefects(mask);
runtimeSec = toc(tStart);

result = struct();
result.processed = I;
result.score = score;
result.rawMask = rawMask;
result.mask = mask;
result.effectiveROI = effectiveROI;
result.roiInfo = roiInfo;
result.stats = stats;
result.runtimeSec = runtimeSec;
result.method = string(method);
result.detRoiMode = string(detRoiMode);
end

function [roi, info] = resolveDetectionROI(I, method, detRoiMode, cfg, roiCfg)
%RESOLVEDETECTIONROI Return the single active ROI mask and boundary info.

[height, width] = size(I);
if strcmp(detRoiMode, 'edge_connected')
    [roi, info] = detectEdgeConnectedROI(I, roiCfg);
elseif strcmp(method, 'improved')
    roi = detectFabricROIv2(I, cfg);
    firstCol = find(roi(1, :), 1, 'first');
    lastCol = find(roi(1, :), 1, 'last');
    if isempty(firstCol)
        leftCut = width;
        rightCut = 0;
    else
        leftCut = firstCol - 1;
        rightCut = width - lastCol;
    end
    transMask = false(height, width);
    selvWidth = max(0, round(roiCfg.diagnosticSelvageWidthPx));
    if leftCut > 0 && selvWidth > 0
        c1 = min(width, leftCut + 1);
        c2 = min(width, leftCut + selvWidth);
        transMask(:, c1:c2) = true;
    end
    if rightCut > 0 && selvWidth > 0
        c2 = max(1, width - rightCut);
        c1 = max(1, width - rightCut - selvWidth + 1);
        transMask(:, c1:c2) = true;
    end
    transMask = transMask & roi;
    info = struct('leftCut', leftCut, 'rightCut', rightCut, ...
        'leftBgEnd', leftCut, 'rightBgEnd', rightCut, ...
        'fallbackTriggered', false, 'fallbackReason', "", ...
        'transitionBandMask', transMask);
else
    roi = true(height, width);
    info = struct('leftCut', 0, 'rightCut', 0, ...
        'leftBgEnd', 0, 'rightBgEnd', 0, ...
        'fallbackTriggered', false, 'fallbackReason', "", ...
        'transitionBandMask', false(height, width));
end
end
