function [roi, info] = detectEdgeConnectedROIv2Step4(I, roiCfg, useStripedMarginSeed, boundCfg)
%DETECTEDGECONNECTEDROIV2STEP4 Isolated Step 4 conservative ROI refinement.
% Extends Step 1 detectEdgeConnectedROI with two strictly controlled controls:
%   1. Configurable transitionMarginPx (E02: [0, 12, 24] px).
%   2. Optional general, symmetric striped-margin background seed (E03):
%      identifies boundary-connected non-fabric margins that have elevated
%      macro-stripe contrast yet markedly suppressed 2D micro-weave texture
%      (both horizontal and vertical gradients) AND a clear brightness shift
%      across >= 6 of 8 horizontal row bands from the outer image border.
%
% When useStripedMarginSeed is false, output matches Step 1 detectEdgeConnectedROI
% bit-for-bit. Applies identically to left and right borders (zero fabric-ID
% or fixed-column hardcoding) with conservative full-image fallback.

validateattributes(I, {'double', 'single'}, ...
    {'2d', 'nonempty', 'nonsparse', 'real', 'finite', '>=', 0, '<=', 1}, ...
    mfilename, 'I');
I = double(I);

if nargin < 2 || isempty(roiCfg)
    roiCfg = defaultStep1ROIConfig();
end
if nargin < 3 || isempty(useStripedMarginSeed)
    useStripedMarginSeed = false;
end
if nargin < 4 || isempty(boundCfg)
    s4 = defaultStep4Config();
    boundCfg = s4.boundaryRefinement;
end

[height, width] = size(I);
roi = true(height, width);

info = struct();
info.leftCut = 0;
info.rightCut = 0;
info.leftBgEnd = 0;
info.rightBgEnd = 0;
info.leftSeedType = "none";
info.rightSeedType = "none";
info.fallbackTriggered = false;
info.fallbackReason = "";
info.bgVotes = zeros(1, width);
info.stripedVotes = zeros(1, width);
info.marginVotes = zeros(1, width);
info.transitionBandMask = false(height, width);

if height < 8 || width < 64
    info.fallbackTriggered = true;
    info.fallbackReason = "image-too-small";
    return;
end

numBands = min(double(roiCfg.numRowBands), floor(height / 2));
minAgree = min(double(roiCfg.minBandAgreement), numBands);
minSeedAgree = min(double(boundCfg.minSeedAgreement), numBands);
bandEdges = round(linspace(1, height + 1, numBands + 1));

coreStart = max(1, round(roiCfg.coreStartFraction * width));
coreEnd = min(width, round(roiCfg.coreEndFraction * width));
if coreEnd - coreStart + 1 < 16
    info.fallbackTriggered = true;
    info.fallbackReason = "core-too-narrow";
    return;
end
coreCols = coreStart:coreEnd;

smoothCols = max(1, round(roiCfg.smoothCols));
bgVotes = zeros(1, width);
stripedVotes = zeros(1, width);
marginVotes = zeros(1, width);

for b = 1:numBands
    rowStart = bandEdges(b);
    rowEnd = bandEdges(b + 1) - 1;
    band = I(rowStart:rowEnd, :);

    colMeanRaw = mean(band, 1);
    colStdRaw = std(band, 0, 1);

    hDiff = abs(diff(band, 1, 2));
    colHGradRaw = [mean(hDiff, 1), mean(hDiff(:, end), 1)];

    if size(band, 1) >= 2
        colVGradRaw = mean(abs(diff(band, 1, 1)), 1);
    else
        colVGradRaw = zeros(1, width);
    end

    colMean = movmean(colMeanRaw, smoothCols, 2, 'Endpoints', 'shrink');
    colStd = movmean(colStdRaw, smoothCols, 2, 'Endpoints', 'shrink');
    colHGrad = movmean(colHGradRaw, smoothCols, 2, 'Endpoints', 'shrink');
    colVGrad = movmean(colVGradRaw, smoothCols, 2, 'Endpoints', 'shrink');

    refMean = median(colMean(coreCols));
    refStd = median(colStd(coreCols));
    refHGrad = median(colHGrad(coreCols));
    refVGrad = median(colVGrad(coreCols));
    madMean = 1.4826 * median(abs(colMean(coreCols) - refMean));

    if refStd < 1e-3 && refHGrad < 1e-4 && refVGrad < 1e-4
        info.fallbackTriggered = true;
        info.fallbackReason = "uniform-core";
        return;
    end

    % Step 1 confirmed background (flat or strongly low-weave).
    isFlatBg = colStd < roiCfg.flatStdRatio * max(refStd, 1e-3);
    isLowWeaveBg = (colHGrad < roiCfg.bgHGradRatio * max(refHGrad, 1e-4)) & ...
        (colVGrad < roiCfg.bgVGradRatio * max(refVGrad, 1e-4));
    isBgBand = isFlatBg | isLowWeaveBg;

    % Step 4 E03 general striped non-fabric margin criterion:
    % Band-level suppressed 2D micro-weave in BOTH directions; combined below
    % with full-column smoothed brightness shift so oscillating horizontal
    % stripes across bands are handled cleanly without right-edge vignetting.
    isStripedBand = (colHGrad < boundCfg.stripedHGradRatio * max(refHGrad, 1e-4)) & ...
        (colVGrad < boundCfg.stripedVGradRatio * max(refVGrad, 1e-4));

    % Step 1 boundary transition ridge adjacent to background.
    meanShiftLimit = max(roiCfg.transMeanAbsMin, roiCfg.transMeanMadFactor * madMean);
    isTransBand = (colStd > roiCfg.transStdRatio * max(refStd, 0.01)) | ...
        (colHGrad > roiCfg.transHGradRatio * max(refHGrad, 1e-3)) | ...
        (abs(colMean - refMean) > meanShiftLimit);

    bgVotes = bgVotes + double(isBgBand);
    stripedVotes = stripedVotes + double(isStripedBand);
    marginVotes = marginVotes + double(isBgBand | isTransBand);
end

colMeanFull = movmean(mean(I, 1), smoothCols, 2, 'Endpoints', 'shrink');
refMeanFull = median(colMeanFull(coreCols));
hasFullMeanShift = abs(colMeanFull - refMeanFull) > boundCfg.stripedMeanAbsMin;

isBgCol = bgVotes >= minAgree;
isStripedCol = (stripedVotes >= minSeedAgree) & hasFullMeanShift;
isMarginCol = (marginVotes >= minAgree) | (useStripedMarginSeed & isStripedCol);

info.bgVotes = bgVotes;
info.stripedVotes = stripedVotes;
info.marginVotes = marginVotes;

[leftCut, leftBgEnd, leftFallback, leftSeed] = walkSideMarginStep4( ...
    isBgCol, isStripedCol, isMarginCol, width, roiCfg, useStripedMarginSeed);
[rightCut, rightBgEnd, rightFallback, rightSeed] = walkSideMarginStep4( ...
    fliplr(isBgCol), fliplr(isStripedCol), fliplr(isMarginCol), width, roiCfg, useStripedMarginSeed);

if leftFallback || rightFallback
    info.fallbackTriggered = true;
    info.fallbackReason = "trim-limit-exceeded";
end

if (leftCut + rightCut) > floor(roiCfg.maxTotalTrimFraction * width)
    leftCut = 0;
    rightCut = 0;
    leftBgEnd = 0;
    rightBgEnd = 0;
    leftSeed = "none";
    rightSeed = "none";
    info.fallbackTriggered = true;
    info.fallbackReason = "combined-trim-limit-exceeded";
end

if leftCut > 0
    roi(:, 1:leftCut) = false;
end
if rightCut > 0
    roi(:, width - rightCut + 1:width) = false;
end

info.leftCut = leftCut;
info.rightCut = rightCut;
info.leftBgEnd = leftBgEnd;
info.rightBgEnd = rightBgEnd;
info.leftSeedType = leftSeed;
info.rightSeedType = rightSeed;

selvWidth = max(0, round(roiCfg.diagnosticSelvageWidthPx));
if selvWidth > 0
    if leftCut > 0
        c1 = min(width, leftCut + 1);
        c2 = min(width, leftCut + selvWidth);
        if c1 <= c2
            info.transitionBandMask(:, c1:c2) = true;
        end
    end
    if rightCut > 0
        c2 = max(1, width - rightCut);
        c1 = max(1, width - rightCut - selvWidth + 1);
        if c1 <= c2
            info.transitionBandMask(:, c1:c2) = true;
        end
    end
    info.transitionBandMask = info.transitionBandMask & roi;
end
end

function [cutPx, bgEndPx, hitLimit, seedType] = walkSideMarginStep4( ...
    isBgCol, isStripedCol, isMarginCol, width, roiCfg, useStripedSeed)
%WALKSIDEMARGINSTEP4 Walk inward from column 1 only when edge-connected seed holds.

cutPx = 0;
bgEndPx = 0;
hitLimit = false;
seedType = "none";

seedLimit = min(width, max(1, round(roiCfg.edgeSeedCols)));
hasClassicBg = any(isBgCol(1:seedLimit));
% Striped seed requires sustained consensus across ALL outer seedLimit columns
% so localized near-edge defects cannot trigger trimming.
hasStripedBg = useStripedSeed && all(isStripedCol(1:seedLimit));

if hasClassicBg
    seedType = "classic_bg";
elseif hasStripedBg
    seedType = "striped_low_weave";
else
    return;
end

maxTrimCols = floor(roiCfg.maxTrimFraction * width);
minNormalRun = max(1, round(roiCfg.minNormalRunCols));

k = 1;
lastMarginCol = 0;
lastBgCol = 0;
normalRun = 0;

while k <= maxTrimCols && normalRun < minNormalRun
    if isBgCol(k) || (hasStripedBg && isStripedCol(k))
        lastBgCol = k;
        lastMarginCol = k;
        normalRun = 0;
    elseif isMarginCol(k)
        lastMarginCol = k;
        normalRun = 0;
    else
        normalRun = normalRun + 1;
    end
    k = k + 1;
end

if normalRun < minNormalRun
    hitLimit = true;
    seedType = "fallback_limit";
    return;
end

if lastMarginCol > 0
    candidateCut = lastMarginCol + round(roiCfg.transitionMarginPx);
    if candidateCut > maxTrimCols
        hitLimit = true;
        seedType = "fallback_limit";
        return;
    end
    cutPx = candidateCut;
    bgEndPx = lastBgCol;
end
end
