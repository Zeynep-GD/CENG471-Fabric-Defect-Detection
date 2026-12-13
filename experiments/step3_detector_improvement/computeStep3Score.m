function [score, effectiveROI, details] = computeStep3Score(methodSpec, I, baseROI, ref, s3Cfg, precomp)
%COMPUTESTEP3SCORE Compute 2D anomaly score map for one Step 3 detector.
% Implements classical image processing detectors explicitly without path
% shadowing or modifying production src/ files.
%
% Inputs:
%   methodSpec - Struct with fields .family and method-specific parameters.
%   I          - Preprocessed 2D double grayscale image in [0, 1].
%   baseROI    - 2D logical mask (Step 1 edge-connected ROI or full image).
%   ref        - Fabric-specific calibration reference struct (may be empty
%                when computing raw intermediate feature maps during calibration).
%   s3Cfg      - Step 3 config struct from defaultStep3Config().
%   precomp    - Optional struct with cached Fourier residual/periodic maps.
%
% Outputs:
%   score        - Nonnegative, finite 2D double anomaly score map (H x W).
%   effectiveROI - Logical valid-support mask (H x W), subset of baseROI.
%   details      - Struct with auxiliary diagnostics (runtimeSec, etc.).

if nargin < 5 || isempty(s3Cfg)
    s3Cfg = defaultStep3Config();
end
if nargin < 6
    precomp = struct();
end

validateattributes(I, {'double', 'single'}, ...
    {'2d', 'nonempty', 'nonsparse', 'real', 'finite'}, mfilename, 'I');
validateattributes(baseROI, {'logical'}, ...
    {'2d', 'nonempty', 'nonsparse'}, mfilename, 'baseROI');
assert(isequal(size(I), size(baseROI)), ...
    'computeStep3Score:SizeMismatch', 'Image and baseROI must share dimensions.');

I = double(I);
effectiveROI = logical(baseROI);
details = struct();
tStart = tic;

family = string(methodSpec.family);

switch family
    case "dog_single"
        score = computeDoGOnROI(I, effectiveROI, methodSpec.sigmaSmall, methodSpec.sigmaLarge);

    case "dog_multiscale"
        nScales = size(methodSpec.scales, 1);
        assert(~isempty(ref) && isfield(ref, 'scaleThresholds') && ...
            numel(ref.scaleThresholds) == nScales, ...
            'computeStep3Score:MissingScaleThresholds', ...
            'Multi-scale DoG requires calibrated per-scale thresholds.');
        agg = "max";
        if isfield(methodSpec, 'fusionMode')
            agg = string(methodSpec.fusionMode);
        end
        if agg == "rms"
            acc = zeros(size(I));
            for k = 1:nScales
                sk = computeDoGOnROI(I, effectiveROI, methodSpec.scales(k, 1), methodSpec.scales(k, 2));
                zk = sk / max(double(ref.scaleThresholds(k)), 1e-12);
                acc = acc + zk.^2;
            end
            score = sqrt(acc / nScales);
        else
            score = zeros(size(I));
            for k = 1:nScales
                sk = computeDoGOnROI(I, effectiveROI, methodSpec.scales(k, 1), methodSpec.scales(k, 2));
                zk = sk / max(double(ref.scaleThresholds(k)), 1e-12);
                score = max(score, zk);
            end
        end
        score(~effectiveROI) = 0;

    case "fourier_residual_mag"
        [resMap, ~, fDiag] = getFourierMaps(I, effectiveROI, ref, s3Cfg, precomp);
        if isfield(methodSpec, 'smoothSigmaPx') && methodSpec.smoothSigmaPx > 0
            score = computeSmoothOnROI(resMap, effectiveROI, double(methodSpec.smoothSigmaPx));
        else
            score = abs(resMap);
        end
        score(~effectiveROI) = 0;
        details.fourierDiag = fDiag;

    case "fourier_dog"
        [resMap, ~, fDiag] = getFourierMaps(I, effectiveROI, ref, s3Cfg, precomp);
        score = computeDoGOnROI(resMap, effectiveROI, methodSpec.sigmaSmall, methodSpec.sigmaLarge);
        score(~effectiveROI) = 0;
        details.fourierDiag = fDiag;

    case "directional_dog"
        dirCfg = s3Cfg.directional;
        sH = computeElongatedDoGOnROI(I, effectiveROI, ...
            [dirCfg.sigmaAcrossSmall, dirCfg.sigmaAlong], ...
            [dirCfg.sigmaAcrossLarge, dirCfg.sigmaAlong]);
        sV = computeElongatedDoGOnROI(I, effectiveROI, ...
            [dirCfg.sigmaAlong, dirCfg.sigmaAcrossSmall], ...
            [dirCfg.sigmaAlong, dirCfg.sigmaAcrossLarge]);
        dirMode = string(methodSpec.direction);
        if dirMode == "horizontal"
            score = sH;
        elseif dirMode == "vertical"
            score = sV;
        elseif dirMode == "fused_hv"
            assert(~isempty(ref) && isfield(ref, 'thresholdH') && isfield(ref, 'thresholdV'), ...
                'computeStep3Score:MissingDirThresholds', ...
                'Fused directional DoG requires thresholdH and thresholdV.');
            zH = sH / max(double(ref.thresholdH), 1e-12);
            zV = sV / max(double(ref.thresholdV), 1e-12);
            score = max(zH, zV);
        else
            error('computeStep3Score:InvalidDirection', 'Unsupported direction: %s', dirMode);
        end
        score(~effectiveROI) = 0;

    case "regional_local_std"
        winPx = double(methodSpec.windowSizePx);
        Ihp = computeHighPassOnROI(I, effectiveROI, double(s3Cfg.regional.highPassSigmaPx));
        [featMap, validSupport] = computeLocalTextureStat(Ihp, effectiveROI, winPx, "std", ...
            s3Cfg.regional.minRelativeValidSupport);
        effectiveROI = effectiveROI & validSupport;
        score = convertRegionalFeatureToScore(featMap, effectiveROI, ref, methodSpec, s3Cfg);
        details.featureMap = featMap;

    case "regional_periodic_energy"
        winPx = double(methodSpec.windowSizePx);
        [~, perMap, fDiag] = getFourierMaps(I, effectiveROI, ref, s3Cfg, precomp);
        [featMap, validSupport] = computeLocalTextureStat(perMap, effectiveROI, winPx, "rms", ...
            s3Cfg.regional.minRelativeValidSupport);
        effectiveROI = effectiveROI & validSupport;
        score = convertRegionalFeatureToScore(featMap, effectiveROI, ref, methodSpec, s3Cfg);
        details.featureMap = featMap;
        details.fourierDiag = fDiag;

    case "gabor_variant"
        normMode = string(methodSpec.normMode);
        cacheField = char("gabor_" + normMode);
        if isstruct(precomp) && isfield(precomp, cacheField) && ~isempty(precomp.(cacheField))
            features = precomp.(cacheField);
            normDiag = struct('mode', normMode, 'cached', true);
        else
            [Inorm, normDiag] = normalizeForGabor(I, effectiveROI, normMode, s3Cfg.gabor);
            features = extractGaborFeaturesSigned(Inorm, s3Cfg.gabor);
        end
        agg = string(methodSpec.aggregation);
        if isempty(ref) || ~isfield(ref, 'gaborMean')
            score = zeros(size(I));
        else
            score = computeGaborZScore(features, ref.gaborMean, ref.gaborStd, ...
                agg, s3Cfg.gabor.featureStdFloor);
        end
        score(~effectiveROI) = 0;
        details.normDiag = normDiag;
        details.features = features;

    case "cue_fusion"
        % Combine 2-3 independently calibrated normalized cues Z_k = S_k / T_k.
        cues = methodSpec.cues;
        nCues = numel(cues);
        fusionMode = "max";
        if isfield(methodSpec, 'fusionMode')
            fusionMode = string(methodSpec.fusionMode);
        end
        if isfield(methodSpec, 'weights')
            weights = double(methodSpec.weights);
        else
            weights = ones(1, nCues);
        end

        acc = zeros(size(I));
        for c = 1:nCues
            subSpec = cues{c};
            subRef = ref.subRefs{c};
            [sc, subROI] = computeStep3Score(subSpec, I, effectiveROI, subRef, s3Cfg, precomp);
            effectiveROI = effectiveROI & subROI;
            zc = weights(c) * (sc / max(double(ref.subThresholds(c)), 1e-12));
            if fusionMode == "rms"
                acc = acc + zc.^2;
            elseif fusionMode == "mean"
                acc = acc + zc;
            else
                acc = max(acc, zc);
            end
        end
        if fusionMode == "rms"
            score = sqrt(acc / max(sum(weights.^2), eps));
        elseif fusionMode == "mean"
            score = acc / max(sum(weights), eps);
        else
            score = acc;
        end
        score(~effectiveROI) = 0;

    otherwise
        error('computeStep3Score:UnknownFamily', 'Unsupported method family: %s', family);
end

% Guarantee finite nonnegative score strictly inside effectiveROI.
score(~isfinite(score)) = 0;
score = max(score, 0);
score(~effectiveROI) = 0;
details.runtimeSec = toc(tStart);
end

function score = computeDoGOnROI(I, roi, sigmaSmall, sigmaLarge)
%COMPUTEDOGONROI Compute |G(sigmaSmall)*I - G(sigmaLarge)*I| inside ROI columns.
% Matches src/improvedScore.m and Step 1 computeDoGOnROI ('symmetric' padding
% on retained columns) so excluded dark margins never bleed into DoG responses.
score = zeros(size(I));
cols = find(any(roi, 1));
if isempty(cols)
    return;
end
J = I(:, cols(1):cols(end));
fine = imgaussfilt(J, double(sigmaSmall), 'Padding', 'symmetric');
coarse = imgaussfilt(J, double(sigmaLarge), 'Padding', 'symmetric');
score(:, cols(1):cols(end)) = abs(fine - coarse);
score(~roi) = 0;
end

function score = computeSmoothOnROI(I, roi, sigmaPx)
%COMPUTESMOOTHONROI Smooth residual inside ROI columns using symmetric padding.
score = zeros(size(I));
cols = find(any(roi, 1));
if isempty(cols)
    return;
end
J = I(:, cols(1):cols(end));
score(:, cols(1):cols(end)) = abs(imgaussfilt(J, double(sigmaPx), 'Padding', 'symmetric'));
score(~roi) = 0;
end

function Ihp = computeHighPassOnROI(I, roi, sigmaPx)
%COMPUTEHIGHPASSONROI Subtract low-frequency illumination inside ROI columns.
Ihp = zeros(size(I));
cols = find(any(roi, 1));
if isempty(cols)
    return;
end
J = I(:, cols(1):cols(end));
Ihp(:, cols(1):cols(end)) = J - imgaussfilt(J, double(sigmaPx), 'Padding', 'symmetric');
Ihp(~roi) = 0;
end

function score = computeElongatedDoGOnROI(I, roi, sigmaSmallVec, sigmaLargeVec)
%COMPUTEELONGATEDDOGONROI Directional Difference-of-Gaussians inside ROI columns.
score = zeros(size(I));
cols = find(any(roi, 1));
if isempty(cols)
    return;
end
J = I(:, cols(1):cols(end));
fine = imgaussfilt(J, double(sigmaSmallVec), 'Padding', 'symmetric');
coarse = imgaussfilt(J, double(sigmaLargeVec), 'Padding', 'symmetric');
score(:, cols(1):cols(end)) = abs(fine - coarse);
score(~roi) = 0;
end

function [resMap, perMap, fDiag] = getFourierMaps(I, roi, ref, s3Cfg, precomp)
%GETFOURIERMAPS Reuse precomputed Fourier maps when available, else compute.
if isstruct(precomp) && isfield(precomp, 'residual') && isfield(precomp, 'periodic') && ...
        isequal(size(precomp.residual), size(I))
    resMap = precomp.residual;
    perMap = precomp.periodic;
    if isfield(precomp, 'fourierDiag')
        fDiag = precomp.fourierDiag;
    else
        fDiag = struct('maxImaginaryResidual', 0);
    end
else
    assert(~isempty(ref) && isfield(ref, 'fourierModel'), ...
        'computeStep3Score:MissingFourierModel', 'Fourier detector requires ref.fourierModel.');
    [resMap, perMap, fDiag] = fourierWeaveModel('apply', I, roi, ref.fourierModel, s3Cfg.fourier);
end
end

function [featMap, validSupport] = computeLocalTextureStat(X, roi, winPx, statType, minRelSupport)
%COMPUTELOCALTEXTURESTAT ROI-normalized local std or RMS via separable box sum.
% Pixels outside roi have zero weight, preventing excluded margins from
% leaking into interior local texture estimates.

w = max(1, round(double(winPx)));
kVert = ones(w, 1);
kHoriz = ones(1, w);

roiD = double(roi);
Xmasked = double(X) .* roiD;

cnt = conv2(conv2(roiD, kVert, 'same'), kHoriz, 'same');
safeCnt = max(cnt, 1);
sumX2 = conv2(conv2(Xmasked.^2, kVert, 'same'), kHoriz, 'same');

if string(statType) == "rms"
    featMap = sqrt(max(sumX2 ./ safeCnt, 0));
else
    sumX = conv2(conv2(Xmasked, kVert, 'same'), kHoriz, 'same');
    meanX = sumX ./ safeCnt;
    varX = max(sumX2 ./ safeCnt - meanX.^2, 0);
    featMap = sqrt(varX);
end

validSupport = roi & (cnt >= double(minRelSupport) * (w * w));
featMap(~validSupport) = 0;
end

function score = convertRegionalFeatureToScore(featMap, effectiveROI, ref, methodSpec, s3Cfg)
%CONVERTREGIONALFEATURETOSCORE Convert local texture map to two-sided anomaly score.
% Captures BOTH decreases (missing weave / smooth patch) and increases
% (fuzzy ball / double yarn) relative to normal texture energy.

normByImage = isfield(methodSpec, 'imageNormalize') && methodSpec.imageNormalize;
floorVal = double(s3Cfg.regional.scaleFloor);

if normByImage
    vals = featMap(effectiveROI);
    if isempty(vals)
        score = zeros(size(featMap));
        return;
    end
    imgMed = median(vals);
    % Measure relative fractional deviation from the image's own median texture.
    score = abs(featMap - imgMed) / max(imgMed, floorVal);
elseif ~isempty(ref) && isfield(ref, 'featMedian') && isfield(ref, 'featScale')
    score = abs(featMap - double(ref.featMedian)) / max(double(ref.featScale), floorVal);
else
    % During calibration before ref stats exist, return the raw feature map.
    score = featMap;
end
score(~effectiveROI) = 0;
end

function [Inorm, normDiag] = normalizeForGabor(I, roi, normMode, gCfg)
%NORMALIZEFORGABOR Apply documented contrast normalization preserving sign.
% Does NOT clip signed normalized outputs into [0, 1].

scaleFloor = double(gCfg.normScaleFloor);
normDiag = struct('mode', normMode, 'minVal', 0, 'maxVal', 0, 'globalMean', 0, 'globalScale', 0);

switch normMode
    case "none"
        Inorm = I;
        normDiag.minVal = min(Inorm(:));
        normDiag.maxVal = max(Inorm(:));

    case "global_robust"
        vals = I(roi);
        if isempty(vals)
            Inorm = zeros(size(I));
            return;
        end
        medVal = median(vals);
        madVal = 1.4826 * median(abs(vals - medVal));
        sc = max(madVal, scaleFloor);
        Inorm = (I - medVal) / sc;
        Inorm(~roi) = 0;
        normDiag.globalMean = medVal;
        normDiag.globalScale = sc;
        normDiag.minVal = min(Inorm(roi));
        normDiag.maxVal = max(Inorm(roi));

    case "local_gaussian"
        sigma = double(gCfg.localNormSigmaPx);
        roiD = double(roi);
        % ROI-normalized Gaussian convolution avoids dark-margin bleed.
        w = imgaussfilt(roiD, sigma, 'Padding', 0, 'FilterDomain', 'spatial');
        safeW = max(w, 1e-6);
        locMean = imgaussfilt(I .* roiD, sigma, 'Padding', 0, 'FilterDomain', 'spatial') ./ safeW;
        locMean2 = imgaussfilt((I.^2) .* roiD, sigma, 'Padding', 0, 'FilterDomain', 'spatial') ./ safeW;
        locStd = sqrt(max(locMean2 - locMean.^2, 0));
        Inorm = (I - locMean) ./ max(locStd, scaleFloor);
        Inorm(~roi) = 0;
        if any(roi(:))
            normDiag.minVal = min(Inorm(roi));
            normDiag.maxVal = max(Inorm(roi));
        end

    otherwise
        error('computeStep3Score:InvalidNormMode', 'Unsupported Gabor normalization: %s', normMode);
end
end

function features = extractGaborFeaturesSigned(I, gCfg)
%EXTRACTGABORFEATURESSIGNED Apply exact Gabor filter bank to signed or [0,1] double images.
% Preserves identical filter ordering ([Orientation, Wavelength]) and bank
% parameters as production src/extractGaborFeatures.m without clipping signed
% contrast-normalized inputs.

validateattributes(I, {'double'}, {'2d', 'nonempty', 'nonsparse', 'real', 'finite'}, ...
    mfilename, 'I');
bank = gabor(double(gCfg.wavelengthsPx), double(gCfg.orientationsDeg), ...
    'SpatialFrequencyBandwidth', double(gCfg.spatialFrequencyBandwidth), ...
    'SpatialAspectRatio', double(gCfg.spatialAspectRatio));
[~, order] = sortrows([[bank.Orientation]' [bank.Wavelength]']);
features = imgaborfilt(I, bank(order));
end

function score = computeGaborZScore(features, refMean, refStd, aggregation, stdFloor)
%COMPUTEGABORZSCORE Combine standardized Gabor channel deviations.

scale = max(double(refStd), double(stdFloor));
nCh = size(features, 3);
score = zeros(size(features, 1), size(features, 2));

for k = 1:nCh
    dev = abs(double(features(:, :, k)) - double(refMean(k))) / scale(k);
    switch aggregation
        case "rms"
            score = score + dev.^2;
        case "max"
            score = max(score, dev);
        case "mean"
            score = score + dev;
        otherwise
            error('computeStep3Score:InvalidAggregation', 'Unsupported aggregation: %s', aggregation);
    end
end

if aggregation == "rms"
    score = sqrt(score / nCh);
elseif aggregation == "mean"
    score = score / nCh;
end
end
