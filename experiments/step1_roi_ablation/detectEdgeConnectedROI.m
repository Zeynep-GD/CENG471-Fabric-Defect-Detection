function [roi, info] = detectEdgeConnectedROI(I, roiCfg)
%DETECTEDGECONNECTEDROI Exclude only boundary-connected non-fabric margins.
% Divides the image height into horizontal row bands, compares each band's
% column-wise intensity and directional gradient statistics against the
% interior fabric core, requires supermajority band agreement, and trims
% strictly from the outer left/right image border until the first sustained
% run of normal-looking fabric columns.
%
% Conservative fallback:
%   - If no confirmed non-fabric background starts at an image border, that
%     border is not trimmed at all.
%   - If an inferred trim exceeds safe width limits, the function falls back
%     conservatively to keeping the full image.
%   - Handles arbitrary widths (including 3796 px) without dropping trailing
%     columns.

validateattributes(I, {'double', 'single'}, ...
    {'2d', 'nonempty', 'nonsparse', 'real', 'finite', '>=', 0, '<=', 1}, ...
    mfilename, 'I');
I = double(I);

if nargin < 2 || isempty(roiCfg)
    roiCfg = defaultStep1ROIConfig();
end

[height, width] = size(I);
roi = true(height, width);

info = struct();
info.leftCut = 0;
info.rightCut = 0;
info.leftBgEnd = 0;
info.rightBgEnd = 0;
info.fallbackTriggered = false;
info.fallbackReason = "";
info.bgVotes = zeros(1, width);
info.marginVotes = zeros(1, width);
info.transitionBandMask = false(height, width);

% Conservative fallback for very small images where core estimation is unsafe.
if height < 8 || width < 64
    info.fallbackTriggered = true;
    info.fallbackReason = "image-too-small";
    return;
end

numBands = min(double(roiCfg.numRowBands), floor(height / 2));
minAgree = min(double(roiCfg.minBandAgreement), numBands);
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
marginVotes = zeros(1, width);

for b = 1:numBands
    rowStart = bandEdges(b);
    rowEnd = bandEdges(b + 1) - 1;
    band = I(rowStart:rowEnd, :);

    % Column-wise mean and standard deviation along the band height.
    colMeanRaw = mean(band, 1);
    colStdRaw = std(band, 0, 1);

    % Horizontal gradient magnitude per column (replicate last column cleanly).
    hDiff = abs(diff(band, 1, 2));
    colHGradRaw = [mean(hDiff, 1), mean(hDiff(:, end), 1)];

    % Vertical gradient magnitude per column.
    if size(band, 1) >= 2
        colVGradRaw = mean(abs(diff(band, 1, 1)), 1);
    else
        colVGradRaw = zeros(1, width);
    end

    % Smooth horizontally to suppress single-thread weave oscillation.
    colMean = movmean(colMeanRaw, smoothCols, 2, 'Endpoints', 'shrink');
    colStd = movmean(colStdRaw, smoothCols, 2, 'Endpoints', 'shrink');
    colHGrad = movmean(colHGradRaw, smoothCols, 2, 'Endpoints', 'shrink');
    colVGrad = movmean(colVGradRaw, smoothCols, 2, 'Endpoints', 'shrink');

    % Robust interior fabric reference values for this row band.
    refMean = median(colMean(coreCols));
    refStd = median(colStd(coreCols));
    refHGrad = median(colHGrad(coreCols));
    refVGrad = median(colVGrad(coreCols));
    madMean = 1.4826 * median(abs(colMean(coreCols) - refMean));

    % If the interior itself is nearly flat, texture-ratio tests are unsafe.
    if refStd < 1e-3 && refHGrad < 1e-4 && refVGrad < 1e-4
        info.fallbackTriggered = true;
        info.fallbackReason = "uniform-core";
        return;
    end

    % Criterion 1: Confirmed non-fabric background (uniform or streaked/low-weave).
    isFlatBg = colStd < roiCfg.flatStdRatio * max(refStd, 1e-3);
    isLowWeaveBg = (colHGrad < roiCfg.bgHGradRatio * max(refHGrad, 1e-4)) & ...
        (colVGrad < roiCfg.bgVGradRatio * max(refVGrad, 1e-4));
    isBgBand = isFlatBg | isLowWeaveBg;

    % Criterion 2: Sharp fabric/background transition ridge immediately next to bg.
    meanShiftLimit = max(roiCfg.transMeanAbsMin, roiCfg.transMeanMadFactor * madMean);
    isTransBand = (colStd > roiCfg.transStdRatio * max(refStd, 0.01)) | ...
        (colHGrad > roiCfg.transHGradRatio * max(refHGrad, 1e-3)) | ...
        (abs(colMean - refMean) > meanShiftLimit);

    bgVotes = bgVotes + double(isBgBand);
    marginVotes = marginVotes + double(isBgBand | isTransBand);
end

isBgCol = bgVotes >= minAgree;
isMarginCol = marginVotes >= minAgree;

info.bgVotes = bgVotes;
info.marginVotes = marginVotes;

% Walk strictly inward from each outer border only if background starts there.
[leftCut, leftBgEnd, leftFallback] = walkSideMargin( ...
    isBgCol, isMarginCol, width, roiCfg);
[rightCut, rightBgEnd, rightFallback] = walkSideMargin( ...
    fliplr(isBgCol), fliplr(isMarginCol), width, roiCfg);

if leftFallback || rightFallback
    info.fallbackTriggered = true;
    info.fallbackReason = "trim-limit-exceeded";
end

% Combined safety check: never discard more than maxTotalTrimFraction of width.
if (leftCut + rightCut) > floor(roiCfg.maxTotalTrimFraction * width)
    leftCut = 0;
    rightCut = 0;
    leftBgEnd = 0;
    rightBgEnd = 0;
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

% Diagnostic-only transition/selvage zone immediately inside detected cuts.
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

function [cutPx, bgEndPx, hitLimit] = walkSideMargin(isBgCol, isMarginCol, width, roiCfg)
%WALKSIDEMARGIN Walk inward from column 1 while edge-connected margin persists.

cutPx = 0;
bgEndPx = 0;
hitLimit = false;

seedLimit = min(width, max(1, round(roiCfg.edgeSeedCols)));
if ~any(isBgCol(1:seedLimit))
    % No confirmed background connected to this image edge -> keep full side.
    return;
end

maxTrimCols = floor(roiCfg.maxTrimFraction * width);
minNormalRun = max(1, round(roiCfg.minNormalRunCols));

k = 1;
lastMarginCol = 0;
lastBgCol = 0;
normalRun = 0;

while k <= maxTrimCols && normalRun < minNormalRun
    if isBgCol(k)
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

% If we hit maxTrimCols without finding a sustained normal fabric run,
% the boundary decision is ambiguous -> fall back conservatively to no cut.
if normalRun < minNormalRun
    hitLimit = true;
    return;
end

if lastMarginCol > 0
    candidateCut = lastMarginCol + round(roiCfg.transitionMarginPx);
    if candidateCut > maxTrimCols
        hitLimit = true;
        return;
    end
    cutPx = candidateCut;
    bgEndPx = lastBgCol;
end
end
