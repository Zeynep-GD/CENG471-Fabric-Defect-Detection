function rec = evaluateMetricsStep1(predMask, rawMask, gtMask, effectiveROI, transitionBandMask, isDefective, regionIoUThreshold)
%EVALUATEMETRICSSTEP1 Compute comprehensive Step 0/1 diagnostic metrics.
% Reuses production evaluateMetrics() and analyzeDefects(), and adds:
%   - Effective ROI safety (retained/excluded GT pixels & components)
%   - One-to-one greedy maximum-IoU region matching at fixed IoU threshold
%   - Area estimation error metrics (signed, absolute, within +/-25%)
%   - Spatial false-positive diagnostics (first 512 cols, outside 512, selvage)
%
% Ground truth is ALWAYS evaluated at full image resolution without ROI masking.

if nargin < 7 || isempty(regionIoUThreshold)
    regionIoUThreshold = 0.10;
end

validateattributes(predMask, {'logical'}, {'2d', 'nonempty'}, mfilename, 'predMask');
validateattributes(rawMask, {'logical'}, {'2d', 'nonempty'}, mfilename, 'rawMask');
validateattributes(gtMask, {'logical'}, {'2d', 'nonempty'}, mfilename, 'gtMask');
validateattributes(effectiveROI, {'logical'}, {'2d', 'nonempty'}, mfilename, 'effectiveROI');
assert(isequal(size(predMask), size(gtMask)) && isequal(size(rawMask), size(gtMask)) ...
    && isequal(size(effectiveROI), size(gtMask)), ...
    'evaluateMetricsStep1:SizeMismatch', 'All masks must share identical dimensions.');

if isempty(transitionBandMask)
    transitionBandMask = false(size(gtMask));
end

[height, width] = size(gtMask);
totalPixels = height * width;

% Reuse production pixel metrics and region summary.
pm = evaluateMetrics(predMask, gtMask);
predStats = analyzeDefects(predMask);

rec = struct();
rec.height = height;
rec.width = width;
rec.isDefective = logical(isDefective);

% Pixel-level confusion matrix and metrics (preserving evaluateMetrics NaN rules).
rec.TP = pm.TP;
rec.FP = pm.FP;
rec.FN = pm.FN;
rec.TN = pm.TN;
rec.precision = pm.precision;
rec.recall = pm.recall;
rec.f1 = pm.f1;
rec.iou = pm.iou;

% Raw (pre-postprocessing) TP and FP.
rec.rawTP = nnz(rawMask & gtMask);
rec.rawFP = nnz(rawMask & ~gtMask);

% Effective ROI safety against full-image ground truth.
gtPx = nnz(gtMask);
retainedGtPx = nnz(gtMask & effectiveROI);
excludedGtPx = nnz(gtMask & ~effectiveROI);
rec.roiAreaPct = 100 * nnz(effectiveROI) / totalPixels;
rec.gtPx = gtPx;
rec.retainedGtPx = retainedGtPx;
rec.excludedGtPx = excludedGtPx;
if gtPx > 0
    rec.gtCoveragePct = 100 * retainedGtPx / gtPx;
else
    rec.gtCoveragePct = NaN;
end

gtCC = bwconncomp(gtMask, 8);
predCC = bwconncomp(predMask, 8);
rec.gtCompCount = gtCC.NumObjects;
rec.predCompCount = predStats.count;

% Component-level ROI safety and legacy 1-px overlap count.
compPartial = 0;
compErased = 0;
legacyHit1Px = 0;
for gIdx = 1:gtCC.NumObjects
    pix = gtCC.PixelIdxList{gIdx};
    nRetained = nnz(effectiveROI(pix));
    if nRetained == 0
        compErased = compErased + 1;
    elseif nRetained < numel(pix)
        compPartial = compPartial + 1;
    end
    if any(predMask(pix))
        legacyHit1Px = legacyHit1Px + 1;
    end
end
rec.gtCompPartiallyExcluded = compPartial;
rec.gtCompCompletelyErased = compErased;
rec.imageAffectedByROI = (gtPx > 0) && (excludedGtPx > 0);
rec.imageCompletelyErased = (gtPx > 0) && (retainedGtPx == 0);
rec.legacyRegionsHit1Px = legacyHit1Px;

% One-to-one greedy maximum-IoU region matching (IoU >= regionIoUThreshold).
% No single predicted component can match more than one GT component.
matched1to1 = matchRegionsOneToOne(predCC, gtCC, regionIoUThreshold);
rec.matchedGtRegions1to1 = matched1to1;
rec.unmatchedPredRegions = max(0, predCC.NumObjects - matched1to1);

% Image-level detection and localization flags.
rec.predictedPx = predStats.totalAreaPx;
rec.hasOverlap1Px = (gtPx > 0) && (pm.TP > 0);
rec.iouGe001 = (gtPx > 0) && ~isnan(pm.iou) && (pm.iou >= 0.01);
rec.iouGe010 = (gtPx > 0) && ~isnan(pm.iou) && (pm.iou >= 0.10);
rec.iouGe050 = (gtPx > 0) && ~isnan(pm.iou) && (pm.iou >= 0.50);
rec.normalAlarm = (~rec.isDefective) && (rec.predictedPx > 0);

% Area estimation metrics.
rec.signedAreaErrorPx = rec.predictedPx - gtPx;
rec.absAreaErrorPx = abs(rec.signedAreaErrorPx);
if gtPx > 0
    rec.within25Pct = (rec.absAreaErrorPx <= 0.25 * gtPx);
else
    rec.within25Pct = false;
end

% Spatial false-positive diagnostics (cols 1..512, outside 512, transition band).
fpMask = predMask & ~gtMask;
first512Mask = false(height, width);
first512Cols = min(512, width);
first512Mask(:, 1:first512Cols) = true;
outside512Mask = ~first512Mask;

nonGtFirst512 = nnz(first512Mask & ~gtMask);
nonGtOutside512 = nnz(outside512Mask & ~gtMask);
nonGtTrans = nnz(transitionBandMask & ~gtMask);

rec.fpFirst512Px = nnz(fpMask & first512Mask);
rec.fpOutside512Px = nnz(fpMask & outside512Mask);
rec.fpTransitionBandPx = nnz(fpMask & transitionBandMask);

rec.fpFirst512RatePct = safeRatePct(rec.fpFirst512Px, nonGtFirst512);
rec.fpOutside512RatePct = safeRatePct(rec.fpOutside512Px, nonGtOutside512);
rec.fpTransitionBandRatePct = safeRatePct(rec.fpTransitionBandPx, nonGtTrans);
end

function matchedCount = matchRegionsOneToOne(predCC, gtCC, iouThr)
%MATCHREGIONSONETOONE Greedy maximum-IoU 1-to-1 component matching.

nPred = predCC.NumObjects;
nGt = gtCC.NumObjects;
matchedCount = 0;
if nPred == 0 || nGt == 0
    return;
end

% Build label image for predicted components for fast intersection counting.
predLabels = labelmatrix(predCC);
iouMat = zeros(nPred, nGt);
predAreas = cellfun(@numel, predCC.PixelIdxList);

for g = 1:nGt
    gPix = gtCC.PixelIdxList{g};
    gArea = numel(gPix);
    touched = predLabels(gPix);
    touched = touched(touched > 0);
    if isempty(touched)
        continue;
    end
    uniqPred = unique(touched);
    for u = 1:numel(uniqPred)
        p = double(uniqPred(u));
        inter = nnz(touched == p);
        unionArea = predAreas(p) + gArea - inter;
        if unionArea > 0
            iouMat(p, g) = inter / unionArea;
        end
    end
end

% Greedily pair highest-IoU unmatched components while IoU >= iouThr.
while true
    [bestIoU, linIdx] = max(iouMat(:));
    if isempty(bestIoU) || bestIoU < iouThr
        break;
    end
    [bestP, bestG] = ind2sub(size(iouMat), linIdx);
    matchedCount = matchedCount + 1;
    iouMat(bestP, :) = -1;
    iouMat(:, bestG) = -1;
end
end

function pct = safeRatePct(num, denom)
%SAFERATEPCT Return percentage or NaN when denominator is zero.

if denom > 0
    pct = 100 * num / denom;
else
    pct = NaN;
end
end
