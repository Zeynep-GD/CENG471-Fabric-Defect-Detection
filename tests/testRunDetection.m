function testRunDetection()
%TESTRUNDETECTION Check the single-image workflow on synthetic inputs.

repoRoot = fileparts(fileparts(mfilename('fullpath')));
originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(repoRoot, 'src'), fullfile(repoRoot, 'config'));
cfg = defaultConfig();
cfg.general.legacy = true;

gray = zeros(64, 83, 'uint8');
gray(22:40, 31:49) = 255;
gray(8, 10) = 255;
raw = repmat(gray, [1 1 3]);
result = runDetection(raw, 'baseline', cfg, []);
assert(isequal(fieldnames(result), ...
    {'processed';'score';'rawMask';'mask';'stats';'runtimeSec';'method'}));
assert(strcmp(result.method, 'baseline'));
assert(isscalar(result.runtimeSec) && isfinite(result.runtimeSec) && result.runtimeSec >= 0);
assert(isequal(size(result.processed), size(result.score), size(result.rawMask), ...
    size(result.mask), size(gray)));
assert(islogical(result.rawMask) && islogical(result.mask));
assert(result.rawMask(31, 40) && result.mask(31, 40));
assert(result.rawMask(8, 10) && ~result.mask(8, 10));
[rawMask, score] = detectBaseline(preprocessImage(raw, cfg), cfg);
assert(isequal(result.rawMask, rawMask) && isequal(result.score, score));
assert(isequal(result.mask, postprocessMask(result.rawMask, cfg)));
assert(isequal(result.stats, analyzeDefects(result.mask)));

% Use a small hand-built reference with the detector's channel ordering.
cfg.gabor.wavelengthsPx = [4 8];
cfg.gabor.orientationsDeg = 0;
cfg.preprocessing.useGaussian = false;
ref.fabricType = "01";
ref.gabor.mean = [3 8];
ref.gabor.std = [2 4];
ref.gabor.wavelengthsPx = cfg.gabor.wavelengthsPx;
ref.gabor.orientationsDeg = cfg.gabor.orientationsDeg;
ref.gabor.filterPairs = [4 0; 8 0];
ref.gabor.preprocessing = cfg.preprocessing;
[x, y] = meshgrid(1:64, 1:40);
texture = 0.5 + 0.3 * sin(x + y);
texture(:, 1:10) = 1;
gabor = runDetection(texture, "gabor", cfg, ref);
assert(strcmp(gabor.method, 'gabor'));
[rawMask, score] = detectGabor(texture, cfg, ref);
assert(isequal(gabor.rawMask, rawMask) && isequal(gabor.score, score));
assert(isequal(gabor.mask, postprocessMask(rawMask, cfg)));

commonCfg = cfg;
commonCfg.gabor.scoreThreshold = 0;
checkCommonROI(texture, 'baseline', commonCfg, []);
checkCommonROI(texture, 'gabor', commonCfg, ref);

cfg.gabor.useFabricROI = true;
ref.gabor.roiPolicy = "edge-plateau-v1";
roi = detectFabricROI(texture, cfg);
assert(any(roi(:)) && ~any(roi(:, 1:10), 'all'));
gabor = runDetection(texture, 'gabor', cfg, ref);
assert(isequal(gabor.mask, postprocessMask(gabor.rawMask, cfg) & roi));
assert(isequal(gabor.stats, analyzeDefects(gabor.mask)));

assertRejects(@() runDetection(raw, 'Baseline', cfg, []), 'runDetection:InvalidMethod');
assertRejects(@() runDetection(raw, ["baseline" "gabor"], cfg, []), 'runDetection:InvalidMethod');
assertRejects(@() runDetection(raw, 'baseline', cfg, ref), 'runDetection:InvalidBaselineReference');
if ~exist('detectGLCM', 'file')
    assertRejects(@() runDetection(raw, 'glcm', cfg, []), 'runDetection:GLCMNotAvailable');
end

originalVisibility = get(groot, 'DefaultFigureVisible');
restoreVisibility = onCleanup(@() set(groot, 'DefaultFigureVisible', originalVisibility));
set(groot, 'DefaultFigureVisible', 'off');
checkVisualization(raw, result, [], 6);
checkVisualization(raw, result, gray > 0, 8);
emptyResult = runDetection(zeros(size(gray), 'uint8'), 'baseline', cfg, []);
checkVisualization(zeros(size(gray), 'uint8'), emptyResult, false(size(gray)), 8);
disp('runDetection checks passed.');
end

function checkCommonROI(texture, method, cfg, ref)
%CHECKCOMMONROI Compare absent, disabled and enabled settings on the same input.

original = runDetection(texture, method, cfg, ref);
cfg.general.useFabricROI = false;
off = runDetection(texture, method, cfg, ref);
assert(isequaln(rmfield(original, 'runtimeSec'), rmfield(off, 'runtimeSec')));
cfg.general.useFabricROI = true;
on = runDetection(texture, method, cfg, ref);
roi = detectFabricROI(on.processed, cfg);
assert(~any(roi(:, 1:10), 'all') && any(roi(:)));
assert(any(off.mask(~roi)));
assert(isequal(on.rawMask, off.rawMask) && isequal(on.score, off.score));
assert(isequal(on.mask, off.mask & roi));
assert(isequal(on.stats, analyzeDefects(on.mask)));
end

function assertRejects(operation, expectedIdentifier)
%ASSERTREJECTS Require a specific error identifier.

try
    operation();
catch exception
    assert(strcmp(exception.identifier, expectedIdentifier), exception.message);
    return;
end
error('testRunDetection:ExpectedError', 'An invalid input was accepted.');
end

function checkVisualization(raw, result, gt, panelCount)
%CHECKVISUALIZATION Count panels in the invisible figure and close it.

visualizeResults(raw, result, gt);
fig = get(groot, 'CurrentFigure');
closeFigure = onCleanup(@() close(fig));
assert(strcmp(fig.Visible, 'off'));
assert(numel(findall(fig, 'Type', 'axes')) == panelCount);
end
