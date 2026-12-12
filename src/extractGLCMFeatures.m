function [windowFeatures, starts] = extractGLCMFeatures(I, cfg)
%EXTRACTGLCMFEATURES Return local contrast, correlation, energy and homogeneity.
% starts.rowStarts and starts.colStarts give the window top-left coordinates.

validateattributes(I, {'double'}, {'2d','nonempty','nonsparse','real','finite','>=',0,'<=',1}, ...
    mfilename, 'I');
w = double(cfg.glcm.windowSizePx);
s = double(cfg.glcm.stridePx);
L = double(cfg.glcm.numGrayLevels);
offsets = double(cfg.glcm.offsetsPx);
integerScalar = {'scalar','real','finite','integer','positive'};
validateattributes(w, {'double'}, integerScalar, mfilename, 'windowSizePx');
validateattributes(s, {'double'}, integerScalar, mfilename, 'stridePx');
validateattributes(L, {'double'}, integerScalar, mfilename, 'numGrayLevels');
validateattributes(offsets, {'double'}, {'2d','ncols',2,'nonempty','real','finite','integer'}, ...
    mfilename, 'offsetsPx');
[imageHeight, imageWidth] = size(I);
if imageHeight < w || imageWidth < w
    error('extractGLCMFeatures:ImageTooSmall', 'Both image dimensions must be at least %d pixels.', w);
end
if any(abs(offsets(:)) >= w)
    error('extractGLCMFeatures:OffsetTooLarge', 'Each offset must allow at least one pair within the window.');
end

% Quantize once. The minimum keeps intensity 1 in the last gray level.
q = min(floor(I * L) + 1, L);
starts.rowStarts = windowStarts(imageHeight, w, s);
starts.colStarts = windowStarts(imageWidth, w, s);
[top, left] = ndgrid(starts.rowStarts, starts.colStarts);
windowOrigins = reshape(top + (left - 1) * imageHeight, 1, []);
features = zeros(numel(windowOrigins), 4);

% Flatten the L-by-L count matrix with the second pixel's level varying fastest.
grayLevels = (1:L)';
[secondLevel, firstLevel] = ndgrid(grayLevels, grayLevels);
transposeCode = (secondLevel(:) - 1) * L + firstLevel(:);
levelGap = abs(firstLevel(:) - secondLevel(:));
contrastWeight = (levelGap .^ 2)';
homogeneityWeight = (1 ./ (1 + levelGap))';
codeCount = L ^ 2;
batchSize = 256; % Bound the size of the pixel and histogram arrays.

for k = 1:size(offsets, 1)
    dr = offsets(k, 1);
    dc = offsets(k, 2);
    validRows = max(1, 1 - dr):min(imageHeight, imageHeight - dr);
    validCols = max(1, 1 - dc):min(imageWidth, imageWidth - dc);
    % Make one pair-code image per direction, with valid partners inside the image.
    pairCodes = zeros(imageHeight, imageWidth);
    pairCodes(validRows, validCols) = ...
        (q(validRows, validCols) - 1) * L + q(validRows + dr, validCols + dc);

    % Clip pair origins again in local coordinates so neither pixel crosses a window edge.
    localRows = max(1, 1 - dr):min(w, w - dr);
    localCols = max(1, 1 - dc):min(w, w - dc);
    pairOffsets = (localRows' - 1) + (localCols - 1) * imageHeight;
    pairCount = numel(pairOffsets);
    for first = 1:batchSize:numel(windowOrigins)
        batch = first:min(first + batchSize - 1, numel(windowOrigins));
        codes = reshape(pairCodes(pairOffsets(:) + windowOrigins(batch)), pairCount, []);
        % Give each window its own L^2 bins in a single vectorized histogram.
        bins = codes + (0:numel(batch) - 1) * codeCount;
        counts = reshape(accumarray(bins(:), 1, [codeCount * numel(batch), 1]), codeCount, []);
        % Adding the transpose makes the matrix symmetric and doubles the pair count.
        probability = (counts + counts(transposeCode, :)) / (2 * pairCount);
        contrast = contrastWeight * probability;
        energy = sum(probability .^ 2, 1);
        homogeneity = homogeneityWeight * probability;

        % Symmetry gives both axes the same marginal mean and variance.
        marginal = reshape(sum(reshape(probability, L, L, []), 1), L, []);
        centered = grayLevels - grayLevels' * marginal;
        variance = sum(marginal .* centered .^ 2, 1);
        products = reshape(reshape(centered, L, 1, []) .* reshape(centered, 1, L, []), codeCount, []);
        covariance = sum(probability .* products, 1);
        % A zero-variance GLCM (for example a flat window) uses correlation 1.
        correlation = ones(size(variance));
        nonzero = variance > 0;
        correlation(nonzero) = covariance(nonzero) ./ variance(nonzero);
        features(batch, :) = features(batch, :) + [contrast; correlation; energy; homogeneity]';
    end
end

% Average directions deliberately so each window has four texture features.
windowFeatures = reshape(features / size(offsets, 1), numel(starts.rowStarts), numel(starts.colStarts), 4);
end

function starts = windowStarts(lengthPx, w, s)
%WINDOWSTARTS Add a flush window when the stride would leave a trailing edge.

last = lengthPx - w + 1;
starts = 1:s:last;
if starts(end) ~= last
    starts(end + 1) = last;
end
end
