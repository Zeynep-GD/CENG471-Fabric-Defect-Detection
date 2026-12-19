function testGLCM()
%TESTGLCM Check local texture features with synthetic images.

repoRoot = fileparts(fileparts(mfilename('fullpath')));
originalPath = path;
originalRng = rng;
restorePath = onCleanup(@() path(originalPath));
restoreRng = onCleanup(@() rng(originalRng));
addpath(fullfile(repoRoot, 'src'), fullfile(repoRoot, 'config'));
rng(42, 'twister');
cfg = defaultConfig();
cfg.glcm.windowSizePx = 12;
cfg.glcm.stridePx = 4;

testQuantizationAndHandExample(cfg);
testToolboxAgreement(cfg);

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
end
