function results = testStep3Synthetic()
%TESTSTEP3SYNTHETIC Run isolated synthetic unit & regression tests for Step 3.
% Covers all 17 verification cases using small, self-contained synthetic
% matrices without accessing any dataset or held-out files.

step3Dir = fileparts(mfilename('fullpath'));
repoRoot = fileparts(fileparts(step3Dir));

originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath( ...
    fullfile(repoRoot, 'config'), ...
    fullfile(repoRoot, 'src'), ...
    fullfile(repoRoot, 'experiments', 'step1_roi_ablation'), ...
    fullfile(repoRoot, 'experiments', 'step2_postprocessing'), ...
    step3Dir);

s3Cfg = defaultStep3Config();
ppCfg = s3Cfg.fixedPostprocessing;

tests = { ...
    'T01_CleanPeriodicWeave', @() testCleanPeriodicWeave(s3Cfg); ...
    'T02_SmallLocalizedSpot', @() testSmallLocalizedSpot(s3Cfg); ...
    'T03_ThinHorizontalDefect', @() testThinHorizontalDefect(s3Cfg); ...
    'T04_ThinVerticalDefect', @() testThinVerticalDefect(s3Cfg); ...
    'T05_WideDisruptedTexture', @() testWideDisruptedTexture(s3Cfg); ...
    'T06_GlobalIlluminationShift', @() testGlobalIlluminationShift(s3Cfg); ...
    'T07_GlobalContrastShift', @() testGlobalContrastShift(s3Cfg); ...
    'T08_ConstantImage', @() testConstantImage(s3Cfg); ...
    'T09_NearZeroNormVariance', @() testNearZeroNormVariance(s3Cfg); ...
    'T10_NonstandardWidth3796', @() testNonstandardWidth3796(s3Cfg); ...
    'T11_FourierConjugateSymmetry', @() testFourierConjugateSymmetry(s3Cfg); ...
    'T12_ScoreNormalization', @() testScoreNormalization(s3Cfg); ...
    'T13_DeterministicCalibration', @() testDeterministicCalibration(s3Cfg); ...
    'T14_ROISupportAccounting', @() testROISupportAccounting(s3Cfg); ...
    'T15_NoPredictionsOutsideROI', @() testNoPredictionsOutsideROI(s3Cfg, ppCfg); ...
    'T16_ValidDimensionsAndFinite', @() testValidDimensionsAndFinite(s3Cfg); ...
    'T17_PostprocessCompatibility', @() testPostprocessCompatibility(s3Cfg, ppCfg)};

nTests = size(tests, 1);
passed = false(nTests, 1);
messages = strings(nTests, 1);

fprintf('=== Running Step 3 Synthetic Tests (%d cases) ===\n', nTests);
for k = 1:nTests
    tName = tests{k, 1};
    tFn = tests{k, 2};
    try
        tFn();
        passed(k) = true;
        messages(k) = "PASS";
        fprintf('  [PASS] %s\n', tName);
    catch ME
        passed(k) = false;
        messages(k) = string(ME.message);
        fprintf('  [FAIL] %s: %s\n', tName, ME.message);
    end
end

results = table(string(tests(:, 1)), passed, messages, ...
    'VariableNames', {'test_name', 'passed', 'message'});
fprintf('Step 3 Synthetic Tests Summary: %d/%d PASSED.\n', nnz(passed), nTests);
assert(all(passed), 'testStep3Synthetic:Failed', ...
    '%d of %d Step 3 synthetic tests failed.', nnz(~passed), nTests);
end

function W = makePeriodicWeave(H, Wcol, periodY, periodX, amp, dcLevel)
[X, Y] = meshgrid(0:Wcol - 1, 0:H - 1);
W = dcLevel + amp * 0.5 * (cos(2 * pi * Y / periodY) + cos(2 * pi * X / periodX));
W = min(max(W, 0), 1);
end

function testCleanPeriodicWeave(s3Cfg)
I1 = makePeriodicWeave(128, 256, 8, 8, 0.15, 0.50);
roi = true(size(I1));
fCfg = s3Cfg.fourier;
fCfg.tileSizePx = 128;
model = fourierWeaveModel('fit', {I1, I1}, {roi, roi}, fCfg);
[res, per, diag] = fourierWeaveModel('apply', I1, roi, model, fCfg);
assert(diag.maxImaginaryResidual < 1e-10, 'Imaginary residual too large.');
assert(std(res(:)) < 0.25 * std(I1(:)), 'Fourier suppression did not attenuate periodic weave.');
assert(std(per(:)) > 0.70 * std(I1(:)), 'Periodic weave component lost expected energy.');
end

function testSmallLocalizedSpot(s3Cfg)
I = makePeriodicWeave(128, 128, 8, 8, 0.08, 0.45);
I(63:65, 63:65) = 0.90;
roi = true(size(I));
spec = struct('name', "fine", 'family', "dog_single", 'sigmaSmall', 1.0, 'sigmaLarge', 3.0);
[sc, effROI] = computeStep3Score(spec, I, roi, struct(), s3Cfg);
assert(isequal(effROI, roi));
spotScore = max(sc(62:66, 62:66), [], 'all');
bgMask = roi;
bgMask(54:74, 54:74) = false;
bgScore = max(sc(bgMask), [], 'all');
assert(spotScore > 2.5 * bgScore, 'Fine DoG did not isolate small bright spot.');
end

function testThinHorizontalDefect(s3Cfg)
I = makePeriodicWeave(128, 128, 6, 6, 0.05, 0.50);
I(64:65, 30:100) = 0.85;
roi = true(size(I));
specH = struct('name', "h", 'family', "directional_dog", 'direction', "horizontal");
specV = struct('name', "v", 'family', "directional_dog", 'direction', "vertical");
scH = computeStep3Score(specH, I, roi, struct(), s3Cfg);
scV = computeStep3Score(specV, I, roi, struct(), s3Cfg);
assert(mean(scH(64:65, 40:90), 'all') > 2.0 * mean(scV(64:65, 40:90), 'all'), ...
    'Horizontal directional filter should dominate vertical filter on horizontal line.');
end

function testThinVerticalDefect(s3Cfg)
I = makePeriodicWeave(128, 128, 6, 6, 0.05, 0.50);
I(20:110, 64:65) = 0.85;
roi = true(size(I));
specH = struct('name', "h", 'family', "directional_dog", 'direction', "horizontal");
specV = struct('name', "v", 'family', "directional_dog", 'direction', "vertical");
scH = computeStep3Score(specH, I, roi, struct(), s3Cfg);
scV = computeStep3Score(specV, I, roi, struct(), s3Cfg);
assert(mean(scV(30:100, 64:65), 'all') > 2.0 * mean(scH(30:100, 64:65), 'all'), ...
    'Vertical directional filter should dominate horizontal filter on vertical line.');
end

function testWideDisruptedTexture(s3Cfg)
I = makePeriodicWeave(128, 256, 6, 6, 0.16, 0.50);
% Smooth disrupted patch (weave disappears, mean intensity unchanged!).
I(40:90, 90:170) = 0.50;
roi = true(size(I));
spec = struct('name', "reg", 'family', "regional_local_std", ...
    'windowSizePx', 16, 'imageNormalize', true);
sc = computeStep3Score(spec, I, roi, struct(), s3Cfg);
interiorScore = mean(sc(50:80, 105:155), 'all');
normalScore = mean(sc(10:30, 10:70), 'all');
assert(interiorScore > 5.0 * max(normalScore, 1e-4), ...
    'Regional local std failed to respond throughout smooth disrupted interior.');
end

function testGlobalIlluminationShift(s3Cfg)
I1 = makePeriodicWeave(96, 128, 6, 6, 0.10, 0.35);
I2 = I1 + 0.20;
roi = true(size(I1));
specDoG = struct('name', "d", 'family', "dog_single", 'sigmaSmall', 1.0, 'sigmaLarge', 3.0);
sc1 = computeStep3Score(specDoG, I1, roi, struct(), s3Cfg);
sc2 = computeStep3Score(specDoG, I2, roi, struct(), s3Cfg);
assert(max(abs(sc1(:) - sc2(:))) < 1e-10, 'DoG should be invariant to global illumination offset.');

specGab = struct('name', "g", 'family', "gabor_variant", 'normMode', "global_robust", 'aggregation', "rms");
[~, ~, d1] = computeStep3Score(specGab, I1, roi, struct(), s3Cfg);
[~, ~, d2] = computeStep3Score(specGab, I2, roi, struct(), s3Cfg);
assert(max(abs(d1.features(:) - d2.features(:))) < 1e-10, ...
    'Global robust contrast-normalized Gabor should be invariant to illumination offset.');
end

function testGlobalContrastShift(s3Cfg)
I1 = makePeriodicWeave(96, 128, 6, 6, 0.08, 0.50);
I2 = 0.50 + 1.5 * (I1 - 0.50);
roi = true(size(I1));
specGab = struct('name', "g", 'family', "gabor_variant", 'normMode', "global_robust", 'aggregation', "rms");
[~, ~, d1] = computeStep3Score(specGab, I1, roi, struct(), s3Cfg);
[~, ~, d2] = computeStep3Score(specGab, I2, roi, struct(), s3Cfg);
assert(max(abs(d1.features(:) - d2.features(:))) < 1e-10, ...
    'Global robust contrast-normalized Gabor should be invariant to global contrast scaling.');

specReg = struct('name', "r", 'family', "regional_local_std", 'windowSizePx', 16, 'imageNormalize', true);
r1 = computeStep3Score(specReg, I1, roi, struct(), s3Cfg);
r2 = computeStep3Score(specReg, I2, roi, struct(), s3Cfg);
assert(max(abs(r1(:) - r2(:))) < 1e-6, ...
    'Image-normalized regional std should be invariant to global contrast scaling.');
end

function testConstantImage(s3Cfg)
I = 0.42 * ones(64, 96);
roi = true(size(I));
specs = { ...
    struct('name', "d", 'family', "dog_single", 'sigmaSmall', 1.0, 'sigmaLarge', 3.0), ...
    struct('name', "h", 'family', "directional_dog", 'direction', "horizontal"), ...
    struct('name', "r", 'family', "regional_local_std", 'windowSizePx', 16, 'imageNormalize', true), ...
    struct('name', "g", 'family', "gabor_variant", 'normMode', "local_gaussian", 'aggregation', "rms")};
for k = 1:numel(specs)
    sc = computeStep3Score(specs{k}, I, roi, struct(), s3Cfg);
    assert(all(isfinite(sc(:))) && all(sc(:) >= 0) && max(sc(:)) < 1e-10, ...
        'Constant image produced non-zero or non-finite score for %s.', specs{k}.name);
end
end

function testNearZeroNormVariance(s3Cfg)
rng(42);
I = 0.50 + 1e-7 * randn(64, 96);
roi = true(size(I));
for mode = ["global_robust", "local_gaussian"]
    spec = struct('name', "g", 'family', "gabor_variant", 'normMode', mode, 'aggregation', "rms");
    [~, ~, det] = computeStep3Score(spec, I, roi, struct(), s3Cfg);
    assert(all(isfinite(det.features(:))), 'Non-finite Gabor features under near-zero variance.');
    assert(abs(det.normDiag.maxVal) < 1e-2, 'Scale floor failed to bound near-zero variance.');
end
end

function testNonstandardWidth3796(s3Cfg)
I = makePeriodicWeave(256, 3796, 6, 8, 0.10, 0.45);
roi = true(256, 3796);
roi(:, 1:120) = false;
fCfg = s3Cfg.fourier;
model = fourierWeaveModel('fit', {I(:, 121:end)}, {true(256, 3676)}, fCfg);
[res, per, diag] = fourierWeaveModel('apply', I, roi, model, fCfg);
assert(isequal(size(res), [256, 3796]) && isequal(size(per), [256, 3796]), ...
    'Fourier output did not preserve 256x3796 dimensions.');
assert(diag.maxImaginaryResidual < 1e-10, 'Imaginary residual non-zero on 3796 width.');
assert(all(res(~roi) == 0), 'Non-zero Fourier residual outside ROI on 3796 width.');
specDoG = struct('name', "d", 'family', "dog_single", 'sigmaSmall', 1.0, 'sigmaLarge', 3.0);
sc = computeStep3Score(specDoG, I, roi, struct(), s3Cfg);
assert(isequal(size(sc), [256, 3796]) && all(sc(~roi) == 0));
end

function testFourierConjugateSymmetry(s3Cfg)
model = struct('peaksFy', [0.14; -0.10; 0.21], 'peaksFx', [0.11; 0.19; -0.05]);
for sz = {[128, 256], [129, 255]}
    H = fourierWeaveModel('mask', sz{1}(1), sz{1}(2), model, s3Cfg.fourier);
    Hu = ifftshift(H);
    uM = mod(-(0:sz{1}(1) - 1), sz{1}(1)) + 1;
    vM = mod(-(0:sz{1}(2) - 1), sz{1}(2)) + 1;
    err = max(abs(Hu(:) - reshape(Hu(uM, vM), [], 1)));
    assert(err < 1e-12, 'Notch mask violated discrete conjugate symmetry (err=%g).', err);
end
end

function testScoreNormalization(s3Cfg)
I = makePeriodicWeave(64, 64, 6, 6, 0.10, 0.50);
I(30:34, 30:34) = 0.90;
roi = true(size(I));
s1 = computeStep3Score(struct('name', "s1", 'family', "dog_single", 'sigmaSmall', 1, 'sigmaLarge', 3), I, roi, struct(), s3Cfg);
s2 = computeStep3Score(struct('name', "s2", 'family', "dog_single", 'sigmaSmall', 2, 'sigmaLarge', 8), I, roi, struct(), s3Cfg);
ref = struct('scaleThresholds', [0.10, 0.05]);
specMS = struct('name', "ms", 'family', "dog_multiscale", 'scales', [1, 3; 2, 8], 'fusionMode', "max");
scMS = computeStep3Score(specMS, I, roi, ref, s3Cfg);
expected = max(s1 / 0.10, s2 / 0.05);
assert(max(abs(scMS(:) - expected(:))) < 1e-12, 'Multi-scale DoG max normalization mismatch.');
end

function testDeterministicCalibration(s3Cfg)
rng(7);
calCache = repmat(struct('fabricType', "00", 'I', [], 'roi', [], 'fourier', struct()), 4, 1);
for j = 1:4
    calCache(j).I = makePeriodicWeave(64, 96, 6, 6, 0.10, 0.50) + 0.01 * randn(64, 96);
    calCache(j).roi = true(64, 96);
end
spec = struct('name', "d", 'family', "dog_single", 'sigmaSmall', 1.0, 'sigmaLarge', 3.0);
[ref1, ~] = calibrateStep3(spec, calCache, s3Cfg, struct());
[ref2, ~] = calibrateStep3(spec, calCache, s3Cfg, struct());
assert(isequal(ref1.f_00.threshold, ref2.f_00.threshold), ...
    'Calibration is not deterministic across repeated runs.');
end

function testROISupportAccounting(s3Cfg)
I = makePeriodicWeave(64, 96, 6, 6, 0.10, 0.50);
roi = false(64, 96);
roi(1:64, 20:96) = true;
% Add an isolated 2x2 island far from the main ROI; 16x16 support < 25%.
roi(5:6, 5:6) = true;
spec = struct('name', "r", 'family', "regional_local_std", 'windowSizePx', 16, 'imageNormalize', true);
[sc, effROI] = computeStep3Score(spec, I, roi, struct(), s3Cfg);
assert(all(effROI(~roi) == false), 'effectiveROI leaked outside baseROI.');
assert(~any(effROI(5:6, 5:6), 'all'), 'Unsupported 2x2 ROI island should be excluded from effectiveROI.');
assert(all(sc(~effROI) == 0), 'Non-zero score outside effectiveROI.');
end

function testNoPredictionsOutsideROI(s3Cfg, ppCfg)
I = makePeriodicWeave(96, 128, 6, 6, 0.10, 0.50);
% Put an extreme defect strictly OUTSIDE the ROI.
I(20:40, 1:25) = 1.0;
roi = true(96, 128);
roi(:, 1:35) = false;
spec = struct('name', "d", 'family', "dog_single", 'sigmaSmall', 1.0, 'sigmaLarge', 3.0);
[sc, effROI] = computeStep3Score(spec, I, roi, struct(), s3Cfg);
mask = postprocessStep2(sc, 0.05, effROI, ppCfg);
assert(~any(mask(~effROI)), 'Predictions appeared outside effectiveROI.');
assert(all(sc(~effROI) == 0), 'Raw score leaked outside effectiveROI.');
end

function testValidDimensionsAndFinite(s3Cfg)
I = makePeriodicWeave(80, 140, 6, 8, 0.10, 0.45);
roi = true(80, 140);
roi(:, 1:12) = false;
fCfg = s3Cfg.fourier;
fCfg.tileSizePx = 64;
fModel = fourierWeaveModel('fit', {I}, {roi}, fCfg);
refF = struct('fourierModel', fModel, 'thresholdH', 0.1, 'thresholdV', 0.1, ...
    'scaleThresholds', [0.1, 0.1], 'featMedian', 0.05, 'featScale', 0.01, ...
    'gaborMean', zeros(1, 12), 'gaborStd', ones(1, 12));
specs = { ...
    struct('name', "d", 'family', "dog_single", 'sigmaSmall', 1, 'sigmaLarge', 3), ...
    struct('name', "ms", 'family', "dog_multiscale", 'scales', [1, 3; 2, 8], 'fusionMode', "max"), ...
    struct('name', "f1", 'family', "fourier_residual_mag", 'smoothSigmaPx', 0), ...
    struct('name', "f2", 'family', "fourier_dog", 'sigmaSmall', 1, 'sigmaLarge', 3), ...
    struct('name', "dir", 'family', "directional_dog", 'direction', "fused_hv"), ...
    struct('name', "r1", 'family', "regional_local_std", 'windowSizePx', 16, 'imageNormalize', false), ...
    struct('name', "r2", 'family', "regional_periodic_energy", 'windowSizePx', 16, 'imageNormalize', false), ...
    struct('name', "g", 'family', "gabor_variant", 'normMode', "local_gaussian", 'aggregation', "rms")};
for k = 1:numel(specs)
    [sc, effROI] = computeStep3Score(specs{k}, I, roi, refF, s3Cfg);
    assert(isequal(size(sc), size(I)) && isequal(size(effROI), size(I)), ...
        'Dimension mismatch in %s.', specs{k}.name);
    assert(isa(sc, 'double') && isreal(sc) && all(isfinite(sc(:))) && all(sc(:) >= 0), ...
        'Invalid score values in %s.', specs{k}.name);
end
end

function testPostprocessCompatibility(s3Cfg, ppCfg)
I = makePeriodicWeave(96, 128, 6, 6, 0.08, 0.45);
I(40:50, 60:70) = 0.95;
roi = true(96, 128);
spec = struct('name', "d", 'family', "dog_single", 'sigmaSmall', 1.0, 'sigmaLarge', 3.0);
[sc, effROI] = computeStep3Score(spec, I, roi, struct(), s3Cfg);
[mask, diag] = postprocessStep2(sc, 0.10, effROI, ppCfg);
assert(islogical(mask) && isequal(size(mask), size(I)));
assert(nnz(mask(40:50, 60:70)) > 20, 'Postprocessing failed to preserve synthetic defect.');
assert(diag.componentsRetained >= 1);
end
