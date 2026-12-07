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

useROI = false;
if isfield(cfg.gabor,'useFabricROI')
    useROI = cfg.gabor.useFabricROI;
    validateattributes(useROI,{'logical'},{'scalar'},mfilename,'useFabricROI');
end
expectedPolicy = "full-image";
if useROI
    expectedPolicy = "edge-plateau-v1";
end
policy = "full-image"; % The original P04 reference has no policy field.
if isfield(texture,'roiPolicy')
    policy = string(texture.roiPolicy);
end
if ~isequal(policy,expectedPolicy)
    error('detectGabor:IncompatibleROI','Reference calibration and detector ROI policies differ.');
end
aggregation = 'rms';
if isfield(cfg.gabor,'scoreAggregation')
    aggregation = cfg.gabor.scoreAggregation;
end
features = extractGaborFeatures(I,cfg);
score = gaborAnomalyScore(features,texture,aggregation);
mask = score > threshold;
if useROI
    mask = mask & detectFabricROI(I,cfg);
end
end
