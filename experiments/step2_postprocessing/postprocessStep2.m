function [finalMask, diag] = postprocessStep2(score, calibratedThreshold, effectiveROI, ppCfg)
%POSTPROCESSSTEP2 Experimental Step 2 classical postprocessing pipeline.
% Applies thresholding (or hysteresis reconstruction), disk opening, disk
% closing, and connected-component filtering (fixed area, confidence-aware,
% or limited shape-aware), while strictly preserving effectiveROI bounds.
%
% Inputs:
%   score               - 2D numeric anomaly score map (H x W).
%   calibratedThreshold - Nonnegative scalar reference threshold T.
%   effectiveROI        - 2D logical mask (H x W) defining valid fabric area.
%   ppCfg               - Configuration struct from defaultStep2Config().
%
% Outputs:
%   finalMask           - 2D logical cleaned mask (H x W), subset of effectiveROI.
%   diag                - Struct containing stage masks, component counts,
%                         hysteresis pixel accounting, and runtimeSec.

validateattributes(score, {'double', 'single'}, ...
    {'2d', 'nonempty', 'nonsparse', 'real', 'finite'}, mfilename, 'score');
validateattributes(calibratedThreshold, {'numeric'}, ...
    {'scalar', 'real', 'finite', 'nonnegative'}, mfilename, 'calibratedThreshold');
validateattributes(effectiveROI, {'logical'}, ...
    {'2d', 'nonempty', 'nonsparse'}, mfilename, 'effectiveROI');
assert(isequal(size(score), size(effectiveROI)), ...
    'postprocessStep2:SizeMismatch', 'score and effectiveROI must share identical dimensions.');

if nargin < 4 || isempty(ppCfg)
    ppCfg = defaultStep2Config();
end

score = double(score);
thr = double(calibratedThreshold);
safeThr = max(thr, 1e-12);

tStart = tic;

% Stage 1: Base single-threshold mask (exact match to detectImproved.m).
baseRawMask = (score > thr) & effectiveROI;

% Optional hysteresis thresholding via 8-connected morphological reconstruction.
hysteresisAddedPx = 0;
hysteresisRetainedRawPx = nnz(baseRawMask);
if ppCfg.useHysteresis
    assert(ppCfg.lowMultiplier <= ppCfg.highMultiplier, ...
        'postprocessStep2:InvalidHysteresisOrder', ...
        'lowMultiplier must be less than or equal to highMultiplier.');
    highThr = double(ppCfg.highMultiplier) * thr;
    lowThr = double(ppCfg.lowMultiplier) * thr;

    % Guard against zero threshold marking zero-valued pixels as foreground.
    if thr > 0
        highMask = (score >= highThr) & effectiveROI;
        lowMask = (score >= lowThr) & effectiveROI;
    else
        highMask = (score > 0) & effectiveROI;
        lowMask = (score > 0) & effectiveROI;
    end
    % Ensure marker is strictly a subset of the support mask.
    highMask = highMask & lowMask;

    if any(highMask(:))
        workMask = logical(imreconstruct(highMask, lowMask, 8)) & effectiveROI;
    else
        workMask = false(size(score));
    end
    hysteresisAddedPx = nnz(workMask & ~baseRawMask);
    hysteresisRetainedRawPx = nnz(workMask & baseRawMask);
else
    workMask = baseRawMask;
end
afterThresholdMask = workMask;

% Stage 2: Optional morphological opening with exact disk structuring element.
if ppCfg.openingRadiusPx > 0
    seOpen = strel('disk', double(ppCfg.openingRadiusPx), 0);
    afterOpenMask = imopen(afterThresholdMask, seOpen) & effectiveROI;
else
    afterOpenMask = afterThresholdMask;
end

% Stage 3: Optional morphological closing with exact disk structuring element.
if ppCfg.closingRadiusPx > 0
    seClose = strel('disk', double(ppCfg.closingRadiusPx), 0);
    afterCloseMask = imclose(afterOpenMask, seClose) & effectiveROI;
else
    afterCloseMask = afterOpenMask;
end

% Stage 4: Connected-component filtering (8-connectivity).
cc = bwconncomp(afterCloseMask, 8);
nComp = cc.NumObjects;
finalMask = false(size(score));

retainedCount = 0;
smallRetainedCount = 0;
shapeRetainedCount = 0;
rejectedCount = 0;

if nComp > 0
    compAreas = zeros(nComp, 1);
    compPeakRatios = zeros(nComp, 1);
    compMeanRatios = zeros(nComp, 1);
    compKept = false(nComp, 1);
    compReason = strings(nComp, 1);

    useAdvanced = ppCfg.useConfidenceFilter || ppCfg.useShapeControl;
    stdMinArea = double(ppCfg.standardMinAreaPx);
    if ~useAdvanced
        stdMinArea = double(ppCfg.minAreaPx);
    end

    for c = 1:nComp
        pix = cc.PixelIdxList{c};
        areaPx = numel(pix);
        vals = score(pix);
        peakRatio = max(vals) / safeThr;
        meanRatio = mean(vals) / safeThr;

        compAreas(c) = areaPx;
        compPeakRatios(c) = peakRatio;
        compMeanRatios(c) = meanRatio;

        if ~useAdvanced
            if stdMinArea <= 0 || areaPx >= stdMinArea
                keep = true;
                reason = "standard_area";
            else
                keep = false;
                reason = "rejected_small";
            end
        else
            keepStd = (stdMinArea <= 0) || (areaPx >= stdMinArea);
            keepConf = false;
            if ppCfg.useConfidenceFilter
                keepConf = (areaPx >= double(ppCfg.smallMinAreaPx)) && ...
                    (peakRatio >= double(ppCfg.strongPeakRatio)) && ...
                    (meanRatio >= double(ppCfg.minMeanRatio));
            end
            keepShape = false;
            if ppCfg.useShapeControl && ~keepStd && ~keepConf
                if areaPx >= double(ppCfg.shapeMinAreaPx) && peakRatio >= double(ppCfg.shapeMinPeakRatio)
                    [rIdx, cIdx] = ind2sub(size(score), pix);
                    boxH = max(rIdx) - min(rIdx) + 1;
                    boxW = max(cIdx) - min(cIdx) + 1;
                    aspectRatio = max(boxH, boxW) / max(1, min(boxH, boxW));
                    keepShape = (aspectRatio >= double(ppCfg.shapeMinAspectRatio));
                end
            end

            keep = keepStd || keepConf || keepShape;
            if keepStd
                reason = "standard_area";
            elseif keepConf
                reason = "small_high_confidence";
                smallRetainedCount = smallRetainedCount + 1;
            elseif keepShape
                reason = "thin_shape_confidence";
                shapeRetainedCount = shapeRetainedCount + 1;
            else
                reason = "rejected";
            end
        end

        compKept(c) = keep;
        compReason(c) = reason;
        if keep
            finalMask(pix) = true;
            retainedCount = retainedCount + 1;
        else
            rejectedCount = rejectedCount + 1;
        end
    end
else
    compAreas = zeros(0, 1);
    compPeakRatios = zeros(0, 1);
    compMeanRatios = zeros(0, 1);
    compKept = false(0, 1);
    compReason = strings(0, 1);
end

% Final safety guarantee: never emit foreground outside effectiveROI.
finalMask = finalMask & effectiveROI;
runtimeSec = toc(tStart);

diag = struct();
diag.runtimeSec = runtimeSec;
diag.baseRawMask = baseRawMask;
diag.afterThresholdMask = afterThresholdMask;
diag.afterOpenMask = afterOpenMask;
diag.afterCloseMask = afterCloseMask;
diag.hysteresisAddedPx = hysteresisAddedPx;
diag.hysteresisRetainedRawPx = hysteresisRetainedRawPx;
diag.totalComponentsBeforeFilter = nComp;
diag.componentsRetained = retainedCount;
diag.smallComponentsRetained = smallRetainedCount;
diag.shapeComponentsRetained = shapeRetainedCount;
diag.componentsRejected = rejectedCount;
diag.compAreas = compAreas;
diag.compPeakRatios = compPeakRatios;
diag.compMeanRatios = compMeanRatios;
diag.compKept = compKept;
diag.compReason = compReason;
end
