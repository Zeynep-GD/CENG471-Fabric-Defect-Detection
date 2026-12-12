function result = runDetection(raw, method, cfg, ref)
%RUNDETECTION Run the selected detector and measure the cleaned defect mask.

if (ischar(method) && isrow(method)) || ...
        (isstring(method) && isscalar(method) && ~ismissing(method))
    method = char(method);
else
    error('runDetection:InvalidMethod', 'Method must be baseline, gabor, glcm, or improved.');
end
if ~ismember(method, {'baseline','gabor','glcm','improved'})
    error('runDetection:InvalidMethod', 'Method must be baseline, gabor, glcm, or improved.');
end
if strcmp(method, 'baseline') && ~isequal(ref, [])
    error('runDetection:InvalidBaselineReference', 'Pass [] as the baseline reference.');
end
if strcmp(method, 'glcm') && ~exist('detectGLCM', 'file')
    error('runDetection:GLCMNotAvailable', 'detectGLCM is not available on the MATLAB path.');
end

imageSize = [size(raw, 1), size(raw, 2)];
timer = tic;
I = preprocessImage(raw, cfg);
assert(isequal(size(I), imageSize), ...
    'runDetection:ProcessedSizeMismatch', 'The processed image must match the input height and width.');
switch method
    case 'baseline'
        [rawMask, score] = detectBaseline(I, cfg);
    case 'gabor'
        [rawMask, score] = detectGabor(I, cfg, ref);
    case 'glcm'
        [rawMask, score] = detectGLCM(I, cfg, ref);
    case 'improved'
        [rawMask, score] = detectImproved(I, cfg, ref);
end
assertMask(rawMask, imageSize);
assert(isnumeric(score) && isequal(size(score), imageSize), ...
    'runDetection:InvalidScore', 'The score must be numeric and match the input height and width.');

mask = postprocessMask(rawMask, cfg);
assertMask(mask, imageSize);
useROI = false;
if isfield(cfg, 'general') && isfield(cfg.general, 'useFabricROI')
    useROI = cfg.general.useFabricROI;
    validateattributes(useROI, {'logical'}, {'scalar'}, mfilename, 'useFabricROI');
end
if useROI || (strcmp(method, 'gabor') && isfield(cfg.gabor, 'useFabricROI') && cfg.gabor.useFabricROI)
    roi = detectFabricROI(I, cfg);
    assertMask(roi, imageSize);
    mask = mask & roi;
end
stats = analyzeDefects(mask);
runtimeSec = toc(timer);

result = struct('processed', I, 'score', score, 'rawMask', rawMask, ...
    'mask', mask, 'stats', stats, 'runtimeSec', runtimeSec, 'method', method);
end

function assertMask(mask, imageSize)
%ASSERTMASK Require one logical value per input pixel.

assert(islogical(mask) && isequal(size(mask), imageSize), ...
    'runDetection:InvalidMask', 'Masks must be logical and match the input height and width.');
end
