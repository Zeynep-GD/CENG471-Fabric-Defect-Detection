function [refByFabric, calStatsTable, calRuntimeSec] = calibrateStep3(methodSpec, calCache, s3Cfg, fourierModelsByFabric, subCalRefs)
%CALIBRATESTEP3 Calibrate one Step 3 detector strictly on normal dev images.
% Uses the same 56 normal calibration images (8 per fabric 00-06) with
% robust per-image upper-tail quantile aggregation:
%   q_j = quantile(score_j(effectiveROI_j), q)
%   T   = median(q_j) + k * max(1.4826 * MAD(q_j), scaleFloor)
%
% For regional texture features, normal location/scale (featMedian, featScale)
% are also learned strictly from normal calibration pixels before calibrating
% the resulting two-sided anomaly score threshold T.
% For Gabor variants, channel means and standard deviations are learned
% strictly from normal calibration pixels inside effectiveROI before
% calibrating the scalar score threshold T.

if nargin < 3 || isempty(s3Cfg)
    s3Cfg = defaultStep3Config();
end
if nargin < 4
    fourierModelsByFabric = struct();
end
if nargin < 5
    subCalRefs = {};
end

tStart = tic;
fabrics = unique([calCache.fabricType]);
nFab = numel(fabrics);

refByFabric = struct();
statRows = cell(nFab, 1);

qLevel = double(s3Cfg.calibration.quantile);
madMult = double(s3Cfg.calibration.madMultiplier);
family = string(methodSpec.family);
scaleFloor = selectScaleFloor(methodSpec, s3Cfg);

for fi = 1:nFab
    fab = fabrics(fi);
    fabKey = char("f_" + fab);
    idx = find([calCache.fabricType] == fab);
    nImg = numel(idx);

    fRef = struct();
    fRef.fabricType = fab;
    fRef.methodName = string(methodSpec.name);
    fRef.family = family;
    fRef.nCalibrationImages = nImg;

    % Attach fabric Fourier weave model when needed.
    if isfield(fourierModelsByFabric, fabKey)
        fRef.fourierModel = fourierModelsByFabric.(fabKey);
    end

    % Step A: Family-specific pre-calibration parameters (normal images only).
    if family == "dog_multiscale"
        nSc = size(methodSpec.scales, 1);
        scaleThresholds = zeros(1, nSc);
        for s = 1:nSc
            subSpec = struct('name', methodSpec.name + "_s" + s, 'family', "dog_single", ...
                'sigmaSmall', methodSpec.scales(s, 1), 'sigmaLarge', methodSpec.scales(s, 2));
            qVec = zeros(nImg, 1);
            for j = 1:nImg
                item = calCache(idx(j));
                [sc, effROI] = computeStep3Score(subSpec, item.I, item.roi, struct(), s3Cfg, item.fourier);
                qVec(j) = safeQuantile(sc(effROI), qLevel);
            end
            [thrS, ~, ~] = robustThresholdFromQuantiles(qVec, madMult, s3Cfg.calibration.intensityScaleFloor);
            scaleThresholds(s) = thrS;
        end
        fRef.scaleThresholds = scaleThresholds;

    elseif family == "directional_dog" && string(methodSpec.direction) == "fused_hv"
        qH = zeros(nImg, 1);
        qV = zeros(nImg, 1);
        specH = struct('name', "tmpH", 'family', "directional_dog", 'direction', "horizontal");
        specV = struct('name', "tmpV", 'family', "directional_dog", 'direction', "vertical");
        for j = 1:nImg
            item = calCache(idx(j));
            [scH, effH] = computeStep3Score(specH, item.I, item.roi, struct(), s3Cfg, item.fourier);
            [scV, effV] = computeStep3Score(specV, item.I, item.roi, struct(), s3Cfg, item.fourier);
            qH(j) = safeQuantile(scH(effH), qLevel);
            qV(j) = safeQuantile(scV(effV), qLevel);
        end
        [fRef.thresholdH, ~, ~] = robustThresholdFromQuantiles(qH, madMult, s3Cfg.calibration.intensityScaleFloor);
        [fRef.thresholdV, ~, ~] = robustThresholdFromQuantiles(qV, madMult, s3Cfg.calibration.intensityScaleFloor);

    elseif (family == "regional_local_std" || family == "regional_periodic_energy") && ...
            ~(isfield(methodSpec, 'imageNormalize') && methodSpec.imageNormalize)
        % Learn normal feature median and robust spread across calibration normals.
        imgMedians = zeros(nImg, 1);
        imgMads = zeros(nImg, 1);
        for j = 1:nImg
            item = calCache(idx(j));
            [featMap, effROI] = computeStep3Score(methodSpec, item.I, item.roi, fRef, s3Cfg, item.fourier);
            vals = featMap(effROI);
            m = median(vals);
            imgMedians(j) = m;
            imgMads(j) = 1.4826 * median(abs(vals - m));
        end
        fRef.featMedian = median(imgMedians);
        % Combine within-image and between-image normal spread conservatively.
        betweenSpread = 1.4826 * median(abs(imgMedians - fRef.featMedian));
        withinSpread = median(imgMads);
        fRef.featScale = max(hypot(withinSpread, betweenSpread), s3Cfg.regional.scaleFloor);

    elseif family == "gabor_variant"
        % Learn per-channel Gabor mean and std strictly inside normal ROI.
        % Keep features for this fabric's 8 normals in memory so Step B does
        % not redundantly recompute the 12-channel Gabor filter bank.
        nCh = numel(s3Cfg.gabor.wavelengthsPx) * numel(s3Cfg.gabor.orientationsDeg);
        sumF = zeros(1, nCh);
        sumF2 = zeros(1, nCh);
        pixTotal = 0;
        fabGaborFeats = cell(nImg, 1);
        for j = 1:nImg
            item = calCache(idx(j));
            [~, effROI, det] = computeStep3Score(methodSpec, item.I, item.roi, struct(), s3Cfg, item.fourier);
            feats = det.features;
            fabGaborFeats{j} = single(feats);
            nPix = nnz(effROI);
            pixTotal = pixTotal + nPix;
            for c = 1:nCh
                plane = feats(:, :, c);
                v = double(plane(effROI));
                sumF(c) = sumF(c) + sum(v);
                sumF2(c) = sumF2(c) + sum(v.^2);
            end
        end
        mu = sumF / max(pixTotal, 1);
        varF = max(sumF2 / max(pixTotal, 1) - mu.^2, 0);
        fRef.gaborMean = mu;
        fRef.gaborStd = sqrt(varF);
        fRef.pixelCount = pixTotal;

    elseif family == "cue_fusion"
        nCues = numel(methodSpec.cues);
        fRef.subRefs = cell(1, nCues);
        fRef.subThresholds = zeros(1, nCues);
        for c = 1:nCues
            subFabRef = subCalRefs{c}.(fabKey);
            fRef.subRefs{c} = subFabRef;
            fRef.subThresholds(c) = subFabRef.threshold;
        end
    end

    % Step B: Evaluate final scalar score distribution on all 8 normal images.
    perImgQ = zeros(nImg, 1);
    perImgMax = zeros(nImg, 1);
    perImgMed = zeros(nImg, 1);
    for j = 1:nImg
        item = calCache(idx(j));
        precompJ = item.fourier;
        if family == "gabor_variant"
            cacheField = char("gabor_" + string(methodSpec.normMode));
            precompJ.(cacheField) = double(fabGaborFeats{j});
        end
        [sc, effROI] = computeStep3Score(methodSpec, item.I, item.roi, fRef, s3Cfg, precompJ);
        vals = single(sc(effROI));
        if isempty(vals)
            perImgQ(j) = 0;
            perImgMax(j) = 0;
            perImgMed(j) = 0;
        else
            sVals = sort(vals);
            nV = numel(sVals);
            qIdx = min(nV, max(1, ceil(qLevel * nV)));
            perImgQ(j) = double(sVals(qIdx));
            perImgMax(j) = double(sVals(end));
            perImgMed(j) = double(sVals(ceil(0.5 * nV)));
        end
    end

    [thr, qMed, qMad] = robustThresholdFromQuantiles(perImgQ, madMult, scaleFloor);
    if isfield(methodSpec, 'fixedThreshold') && ~isempty(methodSpec.fixedThreshold) && ...
            isfinite(methodSpec.fixedThreshold)
        fRef.calibratedRobustThreshold = thr;
        fRef.threshold = double(methodSpec.fixedThreshold);
        thrMode = "fixed_reference";
    else
        fRef.calibratedRobustThreshold = thr;
        fRef.threshold = thr;
        thrMode = "robust_q9999_mad1p5";
    end

    fRef.perImageQuantiles = perImgQ;
    fRef.perImageMax = perImgMax;
    fRef.perImageMedian = perImgMed;
    fRef.qMedian = qMed;
    fRef.qScaledMad = qMad;
    fRef.scaleFloor = scaleFloor;
    fRef.thresholdMode = thrMode;

    refByFabric.(fabKey) = fRef;

    statRows{fi} = table( ...
        string(methodSpec.name), family, fab, nImg, thrMode, ...
        qLevel, madMult, scaleFloor, ...
        qMed, qMad, min(perImgQ), max(perImgQ), ...
        median(perImgMed), max(perImgMax), fRef.threshold, ...
        'VariableNames', { ...
        'method', 'family', 'fabric_type', 'n_cal_images', 'threshold_mode', ...
        'quantile_level', 'mad_multiplier', 'scale_floor', ...
        'q_median', 'q_scaled_mad', 'q_min', 'q_max', ...
        'normal_score_median', 'normal_score_max', 'effective_threshold'});
end

calStatsTable = vertcat(statRows{:});
calRuntimeSec = toc(tStart);
end

function scaleFloor = selectScaleFloor(methodSpec, s3Cfg)
%SELECTSCALEFLOOR Choose scale floor compatible with the score's numeric units.
fam = string(methodSpec.family);
if fam == "dog_multiscale" || fam == "cue_fusion" || ...
        (fam == "directional_dog" && string(methodSpec.direction) == "fused_hv")
    scaleFloor = double(s3Cfg.calibration.ratioScaleFloor);
elseif fam == "gabor_variant"
    scaleFloor = double(s3Cfg.calibration.gaborScaleFloor);
elseif fam == "regional_local_std" || fam == "regional_periodic_energy"
    scaleFloor = double(s3Cfg.calibration.ratioScaleFloor);
else
    scaleFloor = double(s3Cfg.calibration.intensityScaleFloor);
end
end

function [thr, qMed, qScaledMad] = robustThresholdFromQuantiles(qVec, madMult, scaleFloor)
%ROBUSTTHRESHOLDFROMQUANTILES Compute median(q) + k * max(1.4826*MAD(q), floor).
qMed = median(qVec);
qScaledMad = 1.4826 * median(abs(qVec - qMed));
thr = qMed + double(madMult) * max(qScaledMad, double(scaleFloor));
end

function val = safeQuantile(v, q)
%SAFEQUANTILE Deterministic sorted-index quantile matching Step 1 convention.
if isempty(v)
    val = 0;
    return;
end
sVals = sort(double(v(:)));
idx = min(numel(sVals), max(1, ceil(double(q) * numel(sVals))));
val = sVals(idx);
end
