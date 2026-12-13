function varargout = runGLCMStep4(action, varargin)
%RUNGLCMSTEP4 Limited classical GLCM refinement helper for Step 4 E05.
% Supports three controlled configurations while strictly enforcing 100%-in-ROI
% window acceptance via integralImage:
%   1. 'orig_w32'  : 32x32 window, stride 8, 4 averaged offsets (reuses src/extractGLCMFeatures)
%   2. 'small_w16' : 16x16 window, stride 4, 4 averaged offsets (reuses src/extractGLCMFeatures)
%   3. 'dir_w16'   : 16x16 window, stride 4, preserving separate horizontal [0 1]
%                    and vertical [-1 0] GLCM features (8 features total)
%
% Normal reference calibration learns per-feature mean/std strictly on 100%-in-ROI
% windows of the 56 normal calibration images, and optionally calibrates a
% compatible normal per-image maximum threshold (q=1.0, median + 1.5*MAD).

switch string(action)
    case "calibrate"
        [varargout{1:nargout}] = calibrateGLCMStep4(varargin{:});
    case "detect"
        [varargout{1:nargout}] = detectGLCMStep4(varargin{:});
    case "extract_directional"
        [varargout{1:nargout}] = extractDirectionalGLCM(varargin{:});
    otherwise
        error('runGLCMStep4:UnknownAction', 'Unsupported action: %s', string(action));
end
end

function [refByFab, calStatsTable, calRuntimeSec] = calibrateGLCMStep4(spec, calCache, baseCfg, glcmCfg)
%CALIBRATEGLCMSTEP4 Calibrate GLCM feature stats and scalar threshold on normals.

tStart = tic;
fabrics = unique([calCache.fabricType]);
refByFab = struct();
rows = cell(numel(fabrics), 1);

mode = string(spec.mode);
cfgLocal = buildGLCMCfg(baseCfg, mode, glcmCfg);
w = double(cfgLocal.glcm.windowSizePx);
nFeat = 4;
if mode == "dir_w16"
    nFeat = 8;
end

for fi = 1:numel(fabrics)
    fab = fabrics(fi);
    fabKey = char("f_" + fab);
    idx = find([calCache.fabricType] == fab);
    nImg = numel(idx);

    featCell = cell(nImg, 1);
    insideCell = cell(nImg, 1);
    startsCell = cell(nImg, 1);
    validSamples = cell(nImg, 1);

    for j = 1:nImg
        item = calCache(idx(j));
        [feats, starts] = computeFeatures(item.I, mode, cfgLocal);
        inside = acceptedWindowsMask(item.roi, starts, w);
        featCell{j} = feats;
        insideCell{j} = inside;
        startsCell{j} = starts;

        flat = reshape(feats, [], nFeat);
        validSamples{j} = flat(inside(:), :);
    end

    allVals = vertcat(validSamples{:});
    if isempty(allVals)
        mu = zeros(1, nFeat);
        sd = ones(1, nFeat);
    else
        mu = mean(allVals, 1);
        sd = std(allVals, 1, 1);
    end
    sdSafe = max(sd, double(glcmCfg.stdFloor));

    % Compute normal per-image score maxima on accepted windows for compatible threshold.
    perImgMax = zeros(nImg, 1);
    for j = 1:nImg
        winSc = scoreWindows(featCell{j}, mu, sdSafe);
        inside = insideCell{j};
        if any(inside(:))
            perImgMax(j) = max(winSc(inside));
        else
            perImgMax(j) = 0;
        end
    end

    qMed = median(perImgMax);
    qMad = 1.4826 * median(abs(perImgMax - qMed));
    robustThr = qMed + double(glcmCfg.calMadMultiplier) * max(qMad, 0.05);

    if isfield(spec, 'fixedThreshold') && ~isempty(spec.fixedThreshold) && isfinite(spec.fixedThreshold)
        effThr = double(spec.fixedThreshold);
        thrMode = "fixed_z3";
    else
        effThr = robustThr;
        thrMode = "robust_max_mad1p5";
    end

    fRef = struct( ...
        'fabricType', fab, ...
        'name', string(spec.name), ...
        'mode', mode, ...
        'windowSizePx', w, ...
        'stridePx', double(cfgLocal.glcm.stridePx), ...
        'mean', mu, ...
        'std', sdSafe, ...
        'nWindows', size(allVals, 1), ...
        'robustThreshold', robustThr, ...
        'threshold', effThr, ...
        'thresholdMode', thrMode, ...
        'qMedian', qMed, ...
        'qScaledMad', qMad);
    refByFab.(fabKey) = fRef;

    rows{fi} = table(string(spec.name), mode, fab, nImg, w, double(cfgLocal.glcm.stridePx), ...
        size(allVals, 1), thrMode, qMed, qMad, max(perImgMax), effThr, ...
        'VariableNames', {'method', 'mode', 'fabric_type', 'n_cal', 'window_px', 'stride_px', ...
        'n_accepted_windows', 'threshold_mode', 'max_median', 'max_scaled_mad', ...
        'normal_score_max', 'effective_threshold'});
end

calStatsTable = vertcat(rows{:});
calRuntimeSec = toc(tStart);
end

function [score, effROI, rawMask, finalMask, detSec, ppSec] = detectGLCMStep4(spec, item, fRef, baseCfg, glcmCfg, ppCfg)
%DETECTGLCMSTEP4 Score one image with refined GLCM and strict ROI window support.

tD = tic;
mode = string(spec.mode);
cfgLocal = buildGLCMCfg(baseCfg, mode, glcmCfg);
w = double(cfgLocal.glcm.windowSizePx);

[feats, starts] = computeFeatures(item.I, mode, cfgLocal);
inside = acceptedWindowsMask(item.roi, starts, w);
winSc = scoreWindows(feats, fRef.mean, fRef.std);

score = zeros(size(item.I));
effROI = false(size(item.I));
rStarts = starts.rowStarts;
cStarts = starts.colStarts;
for c = 1:numel(cStarts)
    cols = cStarts(c) + (0:w - 1);
    for r = 1:numel(rStarts)
        if inside(r, c)
            rows = rStarts(r) + (0:w - 1);
            score(rows, cols) = max(score(rows, cols), winSc(r, c));
            effROI(rows, cols) = true;
        end
    end
end
effROI = effROI & item.roi;
score(~effROI) = 0;
score(~isfinite(score)) = 0;
detSec = toc(tD);

[finalMask, ppDiag] = postprocessStep2(score, fRef.threshold, effROI, ppCfg);
rawMask = ppDiag.baseRawMask;
ppSec = ppDiag.runtimeSec;
end

function cfgLocal = buildGLCMCfg(baseCfg, mode, glcmCfg)
cfgLocal = baseCfg;
cfgLocal.glcm.numGrayLevels = double(glcmCfg.numGrayLevels);
if mode == "orig_w32"
    cfgLocal.glcm.windowSizePx = double(glcmCfg.origWindowPx);
    cfgLocal.glcm.stridePx = double(glcmCfg.origStridePx);
    cfgLocal.glcm.offsetsPx = double(glcmCfg.origOffsetsPx);
elseif mode == "small_w16"
    cfgLocal.glcm.windowSizePx = double(glcmCfg.smallWindowPx);
    cfgLocal.glcm.stridePx = double(glcmCfg.smallStridePx);
    cfgLocal.glcm.offsetsPx = double(glcmCfg.origOffsetsPx);
elseif mode == "dir_w16"
    cfgLocal.glcm.windowSizePx = double(glcmCfg.smallWindowPx);
    cfgLocal.glcm.stridePx = double(glcmCfg.smallStridePx);
    cfgLocal.glcm.offsetsPx = double(glcmCfg.dirOffsetsPx);
else
    error('runGLCMStep4:UnknownMode', 'Unsupported GLCM mode: %s', mode);
end
end

function [feats, starts] = computeFeatures(I, mode, cfgLocal)
if mode == "dir_w16"
    [feats, starts] = extractDirectionalGLCM(I, cfgLocal);
else
    [feats, starts] = extractGLCMFeatures(I, cfgLocal);
end
end

function [feats8, starts] = extractDirectionalGLCM(I, cfgLocal)
%EXTRACTDIRECTIONALGLCM Extract separate horizontal [0 1] and vertical [-1 0] GLCM features.
% Calls production extractGLCMFeatures once per direction so the mathematical
% co-occurrence definitions remain 100% consistent with src/extractGLCMFeatures.m.
cfgH = cfgLocal;
cfgH.glcm.offsetsPx = [0, 1];
[fH, starts] = extractGLCMFeatures(I, cfgH);

cfgV = cfgLocal;
cfgV.glcm.offsetsPx = [-1, 0];
[fV, ~] = extractGLCMFeatures(I, cfgV);

feats8 = cat(3, fH, fV);
end

function inside = acceptedWindowsMask(roi, starts, w)
%ACCEPTEDWINDOWSMASK Accept a w-by-w window iff 100% of its pixels lie inside roi.
excluded = integralImage(double(~roi));
r = starts.rowStarts;
k = starts.colStarts;
badCount = excluded(r + w, k + w) - excluded(r, k + w) - excluded(r + w, k) + excluded(r, k);
inside = (badCount == 0);
end

function winSc = scoreWindows(feats, mu, sdSafe)
nFeat = numel(mu);
c = reshape(double(mu), 1, 1, nFeat);
s = reshape(double(sdSafe), 1, 1, nFeat);
Z = abs(double(feats) - c) ./ s;
winSc = sqrt(mean(Z.^2, 3));
end
