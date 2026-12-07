function [mask, score] = detectGabor(I, cfg, ref)
%DETECTGABOR Threshold Gabor magnitude deviations from one fabric reference.

required = {'mean','std','wavelengthsPx','orientationsDeg','filterPairs','preprocessing'};
if ~isstruct(ref) || ~isscalar(ref) || ~isfield(ref, 'gabor') || ...
        ~isstruct(ref.gabor) || ~isscalar(ref.gabor) || ~all(isfield(ref.gabor, required))
    error('detectGabor:MissingReference', 'Provide one fabric reference with all required ref.gabor fields.');
end
texture = ref.gabor;
wavelengths = reshape(double(cfg.gabor.wavelengthsPx), 1, []);
orientations = reshape(double(cfg.gabor.orientationsDeg), 1, []);
[wavelengthGrid, orientationGrid] = ndgrid(sort(wavelengths), sort(orientations));
filterPairs = [wavelengthGrid(:) orientationGrid(:)];
if ~isequal(texture.wavelengthsPx, wavelengths) || ~isequal(texture.orientationsDeg, orientations) || ...
        ~isequal(texture.filterPairs, filterPairs)
    error('detectGabor:IncompatibleFilters', 'Reference wavelengths, orientations or channel order differ.');
end
if ~isequal(texture.preprocessing, cfg.preprocessing)
    error('detectGabor:IncompatiblePreprocessing', 'Reference and image must use the same preprocessing settings.');
end

channelCount = size(filterPairs, 1);
attributes = {'vector','numel',channelCount,'real','finite','nonnegative'};
validateattributes(texture.mean, {'numeric'}, attributes, mfilename, 'ref.gabor.mean');
validateattributes(texture.std, {'numeric'}, attributes, mfilename, 'ref.gabor.std');
threshold = cfg.gabor.scoreThreshold;
validateattributes(threshold, {'numeric'}, {'scalar','real','finite','nonnegative'}, mfilename, 'scoreThreshold');

features = extractGaborFeatures(I, cfg);
% The floor stabilizes constant or nearly constant reference channels.
stdFloor = 1e-6;
scale = max(double(texture.std), stdFloor);
sumSquared = zeros(size(I));
for k = 1:channelCount
    deviation = abs(features(:,:,k) - double(texture.mean(k))) / scale(k);
    sumSquared = sumSquared + deviation.^2;
end
score = sqrt(sumSquared / channelCount);
if any(~isfinite(score(:)))
    error('detectGabor:NonfiniteScore', 'The reference statistics produce a nonfinite anomaly score.');
end
mask = score > threshold;
end
