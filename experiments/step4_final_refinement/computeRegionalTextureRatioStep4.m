function varargout = computeRegionalTextureRatioStep4(action, varargin)
%COMPUTEREGIONALTEXTURERATIOSTEP4 Classical periodic-to-total texture ratio detector.
% Implements Step 4 E01 refinement for wide texture-disruption defects:
%   E_periodic = local RMS energy of Fourier-extracted periodic weave inside ROI
%   E_total    = local RMS energy of high-pass normalized texture inside ROI
%   R_periodic = E_periodic / max(E_total, totalEnergyFloor)
%
% Because both numerator and denominator scale linearly with local contrast,
% R_periodic cancels global and slow illumination/contrast drift across scans.
%
% Usage:
%   [ratioMap, validROI] = computeRegionalTextureRatioStep4('ratio', I, perMap, roi, winPx, regCfg)
%   [refByFab, calTbl, calSec] = computeRegionalTextureRatioStep4('calibrate', spec, calCache, regCfg)
%   [score, effROI, mask, detSec] = computeRegionalTextureRatioStep4('score', spec, item, fRef, regCfg)

switch string(action)
    case "ratio"
        [varargout{1:nargout}] = computePeriodicRatioMap(varargin{:});
    case "calibrate"
        [varargout{1:nargout}] = calibrateRegionalRatio(varargin{:});
    case "score"
        [varargout{1:nargout}] = scoreRegionalRatio(varargin{:});
    otherwise
        error('computeRegionalTextureRatioStep4:UnknownAction', 'Unsupported action: %s', string(action));
end
end

function [ratioMap, validROI] = computePeriodicRatioMap(I, perMap, roi, winPx, regCfg)
%COMPUTEPERIODICRATIOMAP Compute ROI-normalized E_periodic / max(E_total, eps).

I = double(I);
perMap = double(perMap);
roi = logical(roi);

% Remove slow illumination drift inside retained ROI columns using symmetric padding.
Ihp = zeros(size(I));
cols = find(any(roi, 1));
if isempty(cols)
    ratioMap = zeros(size(I));
    validROI = false(size(I));
    return;
end
J = I(:, cols(1):cols(end));
Ihp(:, cols(1):cols(end)) = J - imgaussfilt(J, double(regCfg.highPassSigmaPx), 'Padding', 'symmetric');
Ihp(~roi) = 0;

w = max(1, round(double(winPx)));
kV = ones(w, 1);
kH = ones(1, w);
roiD = double(roi);

cnt = conv2(conv2(roiD, kV, 'same'), kH, 'same');
safeCnt = max(cnt, 1);

sumPer2 = conv2(conv2((perMap.^2) .* roiD, kV, 'same'), kH, 'same');
sumTot2 = conv2(conv2((Ihp.^2) .* roiD, kV, 'same'), kH, 'same');

ePeriodic = sqrt(max(sumPer2 ./ safeCnt, 0));
eTotal = sqrt(max(sumTot2 ./ safeCnt, 0));

floorVal = double(regCfg.totalEnergyFloor);
% When texture energy itself is near zero (e.g., constant image), ratio is 0.
ratioMap = ePeriodic ./ max(eTotal, floorVal);
ratioMap(eTotal < 1e-8) = 0;

validROI = roi & (cnt >= double(regCfg.minRelativeValidSupport) * (w * w));
ratioMap(~validROI) = 0;
end

function [refByFab, calStatsTable, calRuntimeSec] = calibrateRegionalRatio(spec, calCache, regCfg)
%CALIBRATEREGIONALRATIO Learn normal fabric ratio median, spread, and threshold.
% Uses ONLY the 56 normal calibration images.

tStart = tic;
fabrics = unique([calCache.fabricType]);
refByFab = struct();
rows = cell(numel(fabrics), 1);

mode = string(spec.mode); % "drop_single", "twosided_single", or "multiscale_min"
qLevel = double(regCfg.calQuantile);
madMult = double(regCfg.calMadMultiplier);
scaleFloor = double(regCfg.scaleFloor);

for fi = 1:numel(fabrics)
    fab = fabrics(fi);
    fabKey = char("f_" + fab);
    idx = find([calCache.fabricType] == fab);
    nImg = numel(idx);

    fRef = struct('fabricType', fab, 'name', string(spec.name), 'mode', mode);

    if mode == "multiscale_min"
        winList = double(spec.windowSizesPx);
        nW = numel(winList);
        fRef.windowSizesPx = winList;
        fRef.ratioMedian = zeros(1, nW);
        fRef.ratioScale = zeros(1, nW);
        fRef.subThresholds = zeros(1, nW);

        cachedMaps = cell(nImg, nW);
        cachedROIs = cell(nImg, nW);
        for wi = 1:nW
            imgMeds = zeros(nImg, 1);
            imgMads = zeros(nImg, 1);
            for j = 1:nImg
                item = calCache(idx(j));
                [rMap, vROI] = computePeriodicRatioMap(item.I, item.fourier.periodic, item.roi, winList(wi), regCfg);
                cachedMaps{j, wi} = single(rMap);
                cachedROIs{j, wi} = vROI;
                vals = rMap(vROI);
                if ~isempty(vals)
                    m = median(vals);
                    imgMeds(j) = m;
                    imgMads(j) = 1.4826 * median(abs(vals - m));
                end
            end
            medRef = median(imgMeds);
            scRef = max(hypot(median(imgMads), 1.4826 * median(abs(imgMeds - medRef))), scaleFloor);
            fRef.ratioMedian(wi) = medRef;
            fRef.ratioScale(wi) = scRef;

            qSub = zeros(nImg, 1);
            for j = 1:nImg
                sc = max(0, medRef - double(cachedMaps{j, wi})) / scRef;
                sc(~cachedROIs{j, wi}) = 0;
                qSub(j) = sortedQuantile(sc(cachedROIs{j, wi}), qLevel);
            end
            fRef.subThresholds(wi) = robustThr(qSub, madMult, 0.05);
        end

        perImgQ = zeros(nImg, 1);
        perImgMax = zeros(nImg, 1);
        for j = 1:nImg
            scMin = inf(size(cachedROIs{j, 1}));
            effROI = true(size(cachedROIs{j, 1}));
            for wi = 1:nW
                effROI = effROI & cachedROIs{j, wi};
                scW = max(0, fRef.ratioMedian(wi) - double(cachedMaps{j, wi})) / fRef.ratioScale(wi);
                zW = scW / max(fRef.subThresholds(wi), 1e-12);
                scMin = min(scMin, zW);
            end
            scMin(~effROI) = 0;
            vals = scMin(effROI);
            perImgQ(j) = sortedQuantile(vals, qLevel);
            perImgMax(j) = max(vals);
        end
        [thr, qMed, qMad] = robustThr(perImgQ, madMult, 0.05);
        fRef.threshold = thr;
        fRef.qMedian = qMed;
        fRef.qScaledMad = qMad;
    else
        winPx = double(spec.windowSizePx);
        fRef.windowSizePx = winPx;
        imgMeds = zeros(nImg, 1);
        imgMads = zeros(nImg, 1);
        cachedMaps = cell(nImg, 1);
        cachedROIs = cell(nImg, 1);
        for j = 1:nImg
            item = calCache(idx(j));
            [rMap, vROI] = computePeriodicRatioMap(item.I, item.fourier.periodic, item.roi, winPx, regCfg);
            cachedMaps{j} = single(rMap);
            cachedROIs{j} = vROI;
            vals = rMap(vROI);
            if ~isempty(vals)
                m = median(vals);
                imgMeds(j) = m;
                imgMads(j) = 1.4826 * median(abs(vals - m));
            end
        end
        medRef = median(imgMeds);
        scRef = max(hypot(median(imgMads), 1.4826 * median(abs(imgMeds - medRef))), scaleFloor);
        fRef.ratioMedian = medRef;
        fRef.ratioScale = scRef;

        perImgQ = zeros(nImg, 1);
        perImgMax = zeros(nImg, 1);
        for j = 1:nImg
            rM = double(cachedMaps{j});
            vROI = cachedROIs{j};
            if mode == "twosided_single"
                sc = abs(rM - medRef) / scRef;
            elseif mode == "drop_imgnorm"
                imgMed = median(rM(vROI));
                sc = max(0, imgMed - rM) / scRef;
            else
                sc = max(0, medRef - rM) / scRef;
            end
            sc(~vROI) = 0;
            vals = sc(vROI);
            perImgQ(j) = sortedQuantile(vals, qLevel);
            perImgMax(j) = max(vals);
        end
        [thr, qMed, qMad] = robustThr(perImgQ, madMult, 0.05);
        fRef.threshold = thr;
        fRef.qMedian = qMed;
        fRef.qScaledMad = qMad;
    end

    refByFab.(fabKey) = fRef;
    rows{fi} = table(string(spec.name), mode, fab, nImg, fRef.ratioMedian(1), fRef.ratioScale(1), ...
        fRef.qMedian, fRef.qScaledMad, max(perImgMax), fRef.threshold, ...
        'VariableNames', {'method', 'mode', 'fabric_type', 'n_cal', 'ratio_median', 'ratio_scale', ...
        'q_median', 'q_scaled_mad', 'normal_score_max', 'effective_threshold'});
end

calStatsTable = vertcat(rows{:});
calRuntimeSec = toc(tStart);
end

function [score, effROI, finalMask, detSec, rawMask, ppSec] = scoreRegionalRatio(spec, item, fRef, regCfg)
%SCOREREGIONALRATIO Compute regional texture ratio anomaly score and mask.

tD = tic;
mode = string(spec.mode);
if mode == "multiscale_min"
    nW = numel(fRef.windowSizesPx);
    score = inf(size(item.I));
    effROI = logical(item.roi);
    for wi = 1:nW
        [rMap, vROI] = computePeriodicRatioMap(item.I, item.fourier.periodic, item.roi, fRef.windowSizesPx(wi), regCfg);
        effROI = effROI & vROI;
        scW = max(0, fRef.ratioMedian(wi) - rMap) / fRef.ratioScale(wi);
        zW = scW / max(fRef.subThresholds(wi), 1e-12);
        score = min(score, zW);
    end
    score(~effROI) = 0;
else
    [rMap, effROI] = computePeriodicRatioMap(item.I, item.fourier.periodic, item.roi, fRef.windowSizePx, regCfg);
    if mode == "twosided_single"
        score = abs(rMap - fRef.ratioMedian) / fRef.ratioScale;
    elseif mode == "drop_imgnorm"
        vals = rMap(effROI);
        if isempty(vals)
            score = zeros(size(rMap));
        else
            score = max(0, median(vals) - rMap) / fRef.ratioScale;
        end
    else
        score = max(0, fRef.ratioMedian - rMap) / fRef.ratioScale;
    end
    score(~effROI) = 0;
end
score(~isfinite(score)) = 0;
score = max(score, 0);
detSec = toc(tD);

tP = tic;
gateMult = 1.0;
if isfield(spec, 'gateMultiplier') && ~isempty(spec.gateMultiplier)
    gateMult = double(spec.gateMultiplier);
end
thr = gateMult * double(fRef.threshold);
rawMask = (score > thr) & effROI;

minArea = double(regCfg.minRegionalAreaPx);
if isfield(spec, 'minAreaPx') && ~isempty(spec.minAreaPx)
    minArea = double(spec.minAreaPx);
end
if minArea > 0
    finalMask = bwareaopen(rawMask, round(minArea), 8) & effROI;
else
    finalMask = rawMask;
end
ppSec = toc(tP);
end

function [thr, qMed, qMad] = robustThr(qVec, madMult, floorVal)
qMed = median(qVec);
qMad = 1.4826 * median(abs(qVec - qMed));
thr = qMed + double(madMult) * max(qMad, double(floorVal));
end

function val = sortedQuantile(v, q)
if isempty(v)
    val = 0;
    return;
end
sv = sort(double(v(:)));
idx = min(numel(sv), max(1, ceil(double(q) * numel(sv))));
val = sv(idx);
end
