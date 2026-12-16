function testGLCM()
%TESTGLCM Check local features and the detection pipeline with synthetic images.

repoRoot = fileparts(fileparts(mfilename('fullpath')));
originalPath = path;
originalRng = rng;
restorePath = onCleanup(@() path(originalPath));
restoreRng = onCleanup(@() rng(originalRng));
addpath(fullfile(repoRoot, 'src'), fullfile(repoRoot, 'config'));
rng(42, 'twister');
cfg = defaultConfig();
cfg.general.legacy = true;

testQuantizationAndHandExample(cfg);
testToolboxAgreement(cfg);
testDetector(cfg);
testROIPolicy(cfg);

largeImage = rand(256, 4096);
timer = tic;
extractGLCMFeatures(largeImage, cfg);
fprintf('GLCM feature extraction on 256 x 4096 pixels: %.3f s.\n', toc(timer));
disp('GLCM checks passed.');
end

function testQuantizationAndHandExample(cfg)
%TESTQUANTIZATIONANDHANDEXAMPLE Check bin edges and a manually counted GLCM.

cfg.glcm.windowSizePx = 2;
cfg.glcm.numGrayLevels = 4;
cfg.glcm.offsetsPx = [0 1];
intensity = [0, 0.25 - eps(0.25), 0.25, 0.5, 0.75, 1 - eps(1), 1];
expectedLevels = [1 1 2 3 4 4 4];
for k = 1:numel(intensity)
    % Every pair starts at level 1. Contrast identifies the other level.
    features = extractGLCMFeatures(repmat([0 intensity(k)], 2, 1), cfg);
    assert(features(1,1,1) == (expectedLevels(k) - 1) ^ 2);
end

cfg.glcm.windowSizePx = 4;
cfg.glcm.numGrayLevels = 2;
% Each row contributes (1,1), (1,2), (2,2). Four rows give [4 4; 0 4].
% Adding its transpose gives [8 4; 4 8]. Divide by 24 to get probabilities.
I = repmat([0 0 1 1], 4, 1);
[features, starts] = extractGLCMFeatures(I, cfg);
assert(isequal(size(features), [1 1 4]) && isa(features, 'double'));
assert(isequal(starts.rowStarts, 1) && isequal(starts.colStarts, 1));
assert(max(abs(reshape(features, 1, 4) - [1/3 1/3 5/18 5/6])) < 1e-10);

% A flat window puts all probability in one diagonal bin and uses correlation 1.
flat = zeros(4);
features = extractGLCMFeatures(flat, cfg);
assert(isequal(reshape(features, 1, 4), [0 1 1 1]));
ref = makeReference(cfg, reshape(features, 1, 4), "synthetic-flat");
ref.glcm.mean(1) = 2e-6;
cfg.glcm.scoreThreshold = 1;
[mask, score] = detectGLCM(flat, cfg, ref);
assert(all(score(:) == 1) && ~any(mask(:)));
end

function testToolboxAgreement(cfg)
%TESTTOOLBOXAGREEMENT Compare clipped window counts via their toolbox features.

cfg.glcm.windowSizePx = 5;
cfg.glcm.stridePx = 4;
I = rand(14, 16);
[features, starts] = extractGLCMFeatures(I, cfg);
assert(isequal(starts.rowStarts, [1 5 9 10]) && isequal(starts.colStarts, [1 5 9 12]));
assert(isequal(size(features), [4 4 4]));

% Extract one direction at a time to compare before orientation averaging.
offsetCount = size(cfg.glcm.offsetsPx, 1);
byOffset = zeros([size(features), offsetCount]);
singleOffsetCfg = cfg;
for k = 1:offsetCount
    singleOffsetCfg.glcm.offsetsPx = cfg.glcm.offsetsPx(k, :);
    byOffset(:,:,:,k) = extractGLCMFeatures(I, singleOffsetCfg);
end
L = cfg.glcm.numGrayLevels;
q = min(floor(I * L) + 1, L);
for c = 1:numel(starts.colStarts)
    cols = starts.colStarts(c) + (0:cfg.glcm.windowSizePx - 1);
    for r = 1:numel(starts.rowStarts)
        rows = starts.rowStarts(r) + (0:cfg.glcm.windowSizePx - 1);
        counts = graycomatrix(q(rows, cols), 'Offset', cfg.glcm.offsetsPx, ...
            'NumLevels', L, 'GrayLimits', [1 L], 'Symmetric', true);
        stats = graycoprops(counts, {'Contrast','Correlation','Energy','Homogeneity'});
        expected = [stats.Contrast; stats.Correlation; stats.Energy; stats.Homogeneity];
        actual = reshape(byOffset(r,c,:,:), 4, offsetCount);
        assert(max(abs(actual - expected), [], 'all') < 1e-10);
        assert(max(abs(reshape(features(r,c,:),4,1) - mean(expected, 2))) < 1e-10);
    end
end

% Independently look up covering windows at each pixel, including trailing edges.
ref = makeReference(cfg, reshape(features, [], 4), "synthetic-random");
Z = abs(features - reshape(ref.glcm.mean, 1, 1, 4)) ./ reshape(max(ref.glcm.std, 1e-6), 1, 1, 4);
windowScores = sqrt(mean(Z .^ 2, 3));
[~, score] = detectGLCM(I, cfg, ref);
for col = 1:size(I, 2)
    coveredCols = col >= starts.colStarts & col < starts.colStarts + cfg.glcm.windowSizePx;
    for row = 1:size(I, 1)
        coveredRows = row >= starts.rowStarts & row < starts.rowStarts + cfg.glcm.windowSizePx;
        assert(abs(score(row, col) - max(windowScores(coveredRows, coveredCols), [], 'all')) < 1e-10);
    end
end
end

function testDetector(cfg)
%TESTDETECTOR Build a normal-only synthetic reference and insert a texture patch.

cfg.preprocessing.useGaussian = false;
cfg.glcm.scoreThreshold = 6;
normals = cell(3, 1);
for k = 1:numel(normals)
    rawNormal = 0.375 + 0.25 * rand(128, 128);
    normals{k} = reshape(extractGLCMFeatures(preprocessImage(rawNormal, cfg), cfg), [], 4);
end
ref = makeReference(cfg, vertcat(normals{:}), ["normal-1";"normal-2";"normal-3"]);

% The patch has the same expected brightness and a wider noise distribution.
raw = 0.375 + 0.25 * rand(448, 448);
patch = false(size(raw));
patch(129:320, 129:320) = true;
raw(patch) = 0.05 + 0.9 * rand(nnz(patch), 1);
background = true(size(raw));
background(97:352, 97:352) = false; % Exclude windows that could overlap the patch.
I = preprocessImage(raw, cfg);
[mask, score] = detectGLCM(I, cfg, ref);
assert(islogical(mask) && isa(score, 'double') && isequal(size(raw), size(mask), size(score)));
assert(all(isfinite(score(:)) & score(:) >= 0) && isequal(mask, score > cfg.glcm.scoreThreshold));
assert(mean(score(patch)) > mean(score(background)));
assert(mean(mask(patch)) > 0.90 && mean(mask(background)) < 0.05);
assert(nnz(mask & patch) > nnz(mask & ~patch));

result = runDetection(raw, 'glcm', cfg, ref);
assert(islogical(result.mask) && isequal(size(result.mask), size(raw)));
assert(isequal(result.rawMask, mask) && isequal(result.score, score));
assert(isequal(result.mask, postprocessMask(mask, cfg)));

missing = ref;
missing.glcm = rmfield(missing.glcm, 'std');
assertRejects(@() detectGLCM(I, cfg, missing), 'detectGLCM:MissingReference');
assertRejects(@() detectGLCM(I, cfg, [ref ref]), 'detectGLCM:MissingReference');
incompatible = ref;
incompatible.glcm.offsetsPx = flipud(ref.glcm.offsetsPx);
assertRejects(@() detectGLCM(I, cfg, incompatible), 'detectGLCM:IncompatibleReference');
incompatible = cfg;
incompatible.preprocessing.useGaussian = true;
assertRejects(@() detectGLCM(I, incompatible, ref), 'detectGLCM:IncompatibleReference');
assertRejects(@() detectGLCM(I(1:31,:), cfg, ref), 'extractGLCMFeatures:ImageTooSmall');
assertRejects(@() extractGLCMFeatures(I(:,1:31), cfg), 'extractGLCMFeatures:ImageTooSmall');
end

function testROIPolicy(cfg)
%TESTROIPOLICY Check reference compatibility and the final mask at a fabric edge.

cfg.preprocessing.useGaussian = false;
cfg.glcm.scoreThreshold = 0;
I = 0.375 + 0.25 * rand(48, 80);
I(:, 1:20) = 1;
ref = makeReference(cfg, reshape(extractGLCMFeatures(I(:, 21:end), cfg), [], 4), "fabric-only");
original = runDetection(I, 'glcm', cfg, ref);
cfg.general.useFabricROI = false;
ref.glcm.roiPolicy = "full-image";
off = runDetection(I, 'glcm', cfg, ref);
assert(isequaln(rmfield(original, 'runtimeSec'), rmfield(off, 'runtimeSec')));

cfg.general.useFabricROI = true;
assertRejects(@() detectGLCM(I, cfg, ref), 'detectGLCM:IncompatibleReference');
legacyRef = ref;
legacyRef.glcm = rmfield(legacyRef.glcm, 'roiPolicy');
assertRejects(@() detectGLCM(I, cfg, legacyRef), 'detectGLCM:IncompatibleReference');
ref.glcm.roiPolicy = "edge-plateau-v1";
on = runDetection(I, 'glcm', cfg, ref);
roi = detectFabricROI(I, cfg);
assert(~any(roi(:, 1:20), 'all') && any(off.mask(~roi)));
% Windows crossing the ROI border no longer paint scores, so edge texture
% cannot reach fabric pixels and the score never exceeds the full-image one.
assert(all(on.score(:) <= off.score(:)) && all(on.score(:, 1:20) == 0, 'all'));
assert(~any(on.rawMask(:, 1:20), 'all') && ~any(on.mask(~roi)));
cfg.general.useFabricROI = false;
assertRejects(@() detectGLCM(I, cfg, ref), 'detectGLCM:IncompatibleReference');
end

function ref = makeReference(cfg, values, ids)
%MAKEREFERENCE Assemble the calibration schema from synthetic window features.

ref.fabricType = "00";
ref.glcm.mean = mean(values, 1);
ref.glcm.std = std(values, 1, 1);
ref.glcm.featureNames = ["contrast","correlation","energy","homogeneity"];
ref.glcm.windowSizePx = cfg.glcm.windowSizePx;
ref.glcm.stridePx = cfg.glcm.stridePx;
ref.glcm.numGrayLevels = cfg.glcm.numGrayLevels;
ref.glcm.offsetsPx = cfg.glcm.offsetsPx;
ref.glcm.referenceImageIds = ids;
ref.glcm.referenceImageCount = numel(ids);
ref.glcm.windowCount = size(values, 1);
ref.glcm.preprocessing = cfg.preprocessing;
end

function assertRejects(operation, expectedIdentifier)
%ASSERTREJECTS Require the documented error for an invalid input.

try
    operation();
catch exception
    assert(strcmp(exception.identifier, expectedIdentifier), exception.message);
    return;
end
error('testGLCM:ExpectedError', 'An invalid input was accepted.');
end
