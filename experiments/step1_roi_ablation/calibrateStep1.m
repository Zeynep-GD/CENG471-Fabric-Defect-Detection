function [refs, statsTable, calRuntimeSec] = calibrateStep1( ...
    calibration, repoRoot, method, roiMode, calMode, cfg, roiCfg)
%CALIBRATESTEP1 Build per-fabric normal references for Step 1 ablations.
% Uses ONLY the 56 normal development calibration images. Supports:
%   method  : 'improved', 'gabor', 'glcm'
%   roiMode : 'original' or 'edge_connected'
%   calMode : 'original' or 'robust'
%
% Mathematical summary:
%   - Improved DoG:
%       original: pooled 0.9999 quantile over all normal in-ROI pixels.
%       robust  : per-image 0.9999 quantiles q_j, then
%                 threshold = median(q) + 1.5 * max(1.4826*MAD(q), 1e-4).
%   - Gabor (12 magnitude channels):
%       original: pooled population mean and std per channel inside ROI.
%       robust  : per-image median and 1.4826*MAD inside ROI, aggregated
%                 across calibration images via median (scale floor 1e-6).
%   - GLCM (32x32 windows, stride 8, 4 features):
%       Window acceptance: a window is accepted iff 100% of its pixels lie
%       inside the ROI (checked via integralImage of ~roi).
%       original: pooled mean and population std across accepted windows.
%       robust  : per-image median and 1.4826*MAD over accepted windows,
%                 aggregated via median across images (scale floor 1e-4).

assert(all(calibration.split == "dev") && ~any(calibration.is_defective ~= 0), ...
    'calibrateStep1:InvalidCalibrationSet', ...
    'Calibration requires normal development images only.');

method = char(string(method));
roiMode = char(string(roiMode));
calMode = char(string(calMode));
assert(ismember(method, {'improved', 'gabor', 'glcm'}), ...
    'calibrateStep1:InvalidMethod', 'Unsupported method: %s', method);
assert(ismember(roiMode, {'original', 'edge_connected'}), ...
    'calibrateStep1:InvalidROIMode', 'Unsupported roiMode: %s', roiMode);
assert(ismember(calMode, {'original', 'robust'}), ...
    'calibrateStep1:InvalidCalMode', 'Unsupported calMode: %s', calMode);

fabrics = unique(calibration.fabric_type);
refs = repmat(struct('fabricType', "", 'method', string(method), ...
    'roiMode', string(roiMode), 'calMode', string(calMode), ...
    'model', struct()), numel(fabrics), 1);

statsRows = cell(numel(fabrics), 1);
tStart = tic;

for f = 1:numel(fabrics)
    fabric = fabrics(f);
    rows = sortrows(calibration(calibration.fabric_type == fabric, :), 'image_id');
    nImgs = height(rows);
    assert(nImgs > 0, 'calibrateStep1:EmptyFabric', 'No calibration images for fabric %s.', fabric);

    leftCuts = zeros(nImgs, 1);
    rightCuts = zeros(nImgs, 1);
    roiFracs = zeros(nImgs, 1);

    switch method
        case 'improved'
            perImgVals = cell(nImgs, 1);
            perImgQ = zeros(nImgs, 1);
            q = cfg.improved.quantile;
            for j = 1:nImgs
                I = preprocessImage(imread(fullfile(repoRoot, rows.image_path(j))), cfg);
                [roi, rInfo] = computeCalibrationROI(I, method, roiMode, cfg, roiCfg);
                leftCuts(j) = rInfo.leftCut;
                rightCuts(j) = rInfo.rightCut;
                roiFracs(j) = nnz(roi) / numel(roi);

                score = computeDoGOnROI(I, roi, cfg.improved.sigmaPx);
                vals = single(score(roi));
                perImgVals{j} = vals;
                sVals = sort(vals);
                perImgQ(j) = double(sVals(ceil(q * numel(sVals))));
            end
            pooled = sort(vertcat(perImgVals{:}));
            pooledThreshold = double(pooled(ceil(q * numel(pooled))));
            medQ = median(perImgQ);
            madQ = 1.4826 * median(abs(perImgQ - medQ));
            robustThreshold = medQ + 1.5 * max(madQ, 1e-4);

            if strcmp(calMode, 'original')
                effThreshold = pooledThreshold;
            else
                effThreshold = robustThreshold;
            end

            model = struct();
            model.threshold = effThreshold;
            model.pooledThreshold = pooledThreshold;
            model.robustThreshold = robustThreshold;
            model.perImageQuantiles = perImgQ;
            model.medianQuantile = medQ;
            model.scaledMadQuantile = madQ;
            model.quantile = q;
            model.sigmaPx = cfg.improved.sigmaPx;
            model.referenceImageIds = rows.image_id;
            model.sampleCount = numel(pooled);
            model.scaleFloor = 1e-4;

            statsRows{f} = table(string(method), string(roiMode), string(calMode), fabric, ...
                nImgs, numel(pooled), mean(leftCuts), mean(rightCuts), 100 * mean(roiFracs), ...
                effThreshold, medQ, madQ, min(perImgQ), max(perImgQ), ...
                NaN, NaN, NaN, NaN, ...
                'VariableNames', {'method','roiMode','calMode','fabric_type', ...
                'calImageCount','sampleCount','meanLeftCutPx','meanRightCutPx','meanRoiAreaPct', ...
                'effectiveThreshold','locationSummary','scaleSummary','minPerImageStat','maxPerImageStat', ...
                'meanChannelCenter','meanChannelScale','minChannelScale','maxChannelScale'});

        case 'gabor'
            wavelengths = reshape(double(cfg.gabor.wavelengthsPx), 1, []);
            orientations = reshape(double(cfg.gabor.orientationsDeg), 1, []);
            [wGrid, oGrid] = ndgrid(sort(wavelengths), sort(orientations));
            filterPairs = [wGrid(:), oGrid(:)];
            nCh = size(filterPairs, 1);

            sums = zeros(1, nCh);
            sumsSq = zeros(1, nCh);
            totalPx = 0;
            perImgMed = zeros(nImgs, nCh);
            perImgMad = zeros(nImgs, nCh);

            for j = 1:nImgs
                I = preprocessImage(imread(fullfile(repoRoot, rows.image_path(j))), cfg);
                [roi, rInfo] = computeCalibrationROI(I, method, roiMode, cfg, roiCfg);
                leftCuts(j) = rInfo.leftCut;
                rightCuts(j) = rInfo.rightCut;
                roiFracs(j) = nnz(roi) / numel(roi);

                features = extractGaborFeatures(I, cfg);
                for k = 1:nCh
                    ch = features(:, :, k);
                    vals = double(ch(roi));
                    sums(k) = sums(k) + sum(vals);
                    sumsSq(k) = sumsSq(k) + sum(vals .^ 2);
                    mVal = median(vals);
                    perImgMed(j, k) = mVal;
                    perImgMad(j, k) = 1.4826 * median(abs(vals - mVal));
                end
                totalPx = totalPx + nnz(roi);
            end

            origMean = sums / totalPx;
            origStd = sqrt(max(sumsSq / totalPx - origMean .^ 2, 0));
            robLoc = median(perImgMed, 1);
            robScale = max(median(perImgMad, 1), 1e-6);

            if strcmp(calMode, 'original')
                center = origMean;
                scale = origStd;
            else
                center = robLoc;
                scale = robScale;
            end

            model = struct();
            model.mean = center;
            model.std = scale;
            model.originalMean = origMean;
            model.originalStd = origStd;
            model.robustLocation = robLoc;
            model.robustScale = robScale;
            model.threshold = cfg.gabor.scoreThreshold;
            model.wavelengthsPx = wavelengths;
            model.orientationsDeg = orientations;
            model.filterPairs = filterPairs;
            model.preprocessing = cfg.preprocessing;
            model.referenceImageIds = rows.image_id;
            model.sampleCount = totalPx;
            model.scaleFloor = 1e-6;

            statsRows{f} = table(string(method), string(roiMode), string(calMode), fabric, ...
                nImgs, totalPx, mean(leftCuts), mean(rightCuts), 100 * mean(roiFracs), ...
                cfg.gabor.scoreThreshold, mean(center), mean(scale), min(center), max(center), ...
                mean(center), mean(scale), min(scale), max(scale), ...
                'VariableNames', {'method','roiMode','calMode','fabric_type', ...
                'calImageCount','sampleCount','meanLeftCutPx','meanRightCutPx','meanRoiAreaPct', ...
                'effectiveThreshold','locationSummary','scaleSummary','minPerImageStat','maxPerImageStat', ...
                'meanChannelCenter','meanChannelScale','minChannelScale','maxChannelScale'});

        case 'glcm'
            w = double(cfg.glcm.windowSizePx);
            perImgWindows = cell(nImgs, 1);
            perImgMed = zeros(nImgs, 4);
            perImgMad = zeros(nImgs, 4);
            validImgCount = 0;

            for j = 1:nImgs
                I = preprocessImage(imread(fullfile(repoRoot, rows.image_path(j))), cfg);
                [roi, rInfo] = computeCalibrationROI(I, method, roiMode, cfg, roiCfg);
                leftCuts(j) = rInfo.leftCut;
                rightCuts(j) = rInfo.rightCut;
                roiFracs(j) = nnz(roi) / numel(roi);

                [features, starts] = extractGLCMFeatures(I, cfg);
                vals = reshape(features, [], 4);

                % Accept a 32x32 window iff 100% of its pixels lie inside roi.
                if ~all(roi(:))
                    excluded = integralImage(double(~roi));
                    rStarts = starts.rowStarts;
                    cStarts = starts.colStarts;
                    excludedCounts = excluded(rStarts + w, cStarts + w) ...
                        - excluded(rStarts, cStarts + w) ...
                        - excluded(rStarts + w, cStarts) ...
                        + excluded(rStarts, cStarts);
                    vals = vals(excludedCounts(:) == 0, :);
                end

                if ~isempty(vals)
                    validImgCount = validImgCount + 1;
                    perImgWindows{validImgCount} = vals;
                    mVal = median(vals, 1);
                    perImgMed(validImgCount, :) = mVal;
                    perImgMad(validImgCount, :) = 1.4826 * median(abs(vals - mVal), 1);
                end
            end

            assert(validImgCount > 0, 'calibrateStep1:NoGLCMWindows', ...
                'No valid GLCM windows found inside ROI for fabric %s.', fabric);
            allVals = vertcat(perImgWindows{1:validImgCount});
            perImgMed = perImgMed(1:validImgCount, :);
            perImgMad = perImgMad(1:validImgCount, :);

            origMean = mean(allVals, 1);
            origStd = std(allVals, 1, 1);
            robLoc = median(perImgMed, 1);
            robScale = max(median(perImgMad, 1), 1e-4);

            if strcmp(calMode, 'original')
                center = origMean;
                scale = origStd;
            else
                center = robLoc;
                scale = robScale;
            end

            model = struct();
            model.mean = center;
            model.std = scale;
            model.originalMean = origMean;
            model.originalStd = origStd;
            model.robustLocation = robLoc;
            model.robustScale = robScale;
            model.threshold = cfg.glcm.scoreThreshold;
            model.featureNames = ["contrast", "correlation", "energy", "homogeneity"];
            model.windowSizePx = cfg.glcm.windowSizePx;
            model.stridePx = cfg.glcm.stridePx;
            model.numGrayLevels = cfg.glcm.numGrayLevels;
            model.offsetsPx = cfg.glcm.offsetsPx;
            model.preprocessing = cfg.preprocessing;
            model.referenceImageIds = rows.image_id;
            model.sampleCount = size(allVals, 1);
            model.scaleFloor = 1e-4;

            statsRows{f} = table(string(method), string(roiMode), string(calMode), fabric, ...
                nImgs, size(allVals, 1), mean(leftCuts), mean(rightCuts), 100 * mean(roiFracs), ...
                cfg.glcm.scoreThreshold, mean(center), mean(scale), min(center), max(center), ...
                mean(center), mean(scale), min(scale), max(scale), ...
                'VariableNames', {'method','roiMode','calMode','fabric_type', ...
                'calImageCount','sampleCount','meanLeftCutPx','meanRightCutPx','meanRoiAreaPct', ...
                'effectiveThreshold','locationSummary','scaleSummary','minPerImageStat','maxPerImageStat', ...
                'meanChannelCenter','meanChannelScale','minChannelScale','maxChannelScale'});
    end

    refs(f).fabricType = fabric;
    refs(f).model = model;
end

calRuntimeSec = toc(tStart);
statsTable = vertcat(statsRows{:});
end

function [roi, info] = computeCalibrationROI(I, method, roiMode, cfg, roiCfg)
%COMPUTECALIBRATIONROI Compute the calibration-time ROI without stacking.

[height, width] = size(I);
if strcmp(roiMode, 'edge_connected')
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
    info = struct('leftCut', leftCut, 'rightCut', rightCut);
else
    % Original Gabor and GLCM calibrate over the full image (useROI = false).
    roi = true(height, width);
    info = struct('leftCut', 0, 'rightCut', 0);
end
end

function score = computeDoGOnROI(I, roi, sigmaPx)
%COMPUTEDOGONROI Apply DoG band-pass filter on retained ROI columns only.

cols = find(roi(1, :));
score = zeros(size(I));
if isempty(cols)
    return;
end
J = I(:, cols);
response = abs(imgaussfilt(J, sigmaPx(1), 'Padding', 'symmetric') - ...
    imgaussfilt(J, sigmaPx(2), 'Padding', 'symmetric'));
score(:, cols) = response;
end
