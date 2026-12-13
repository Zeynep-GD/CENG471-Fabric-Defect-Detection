function results = testStep4Synthetic()
%TESTSTEP4SYNTHETIC Run isolated synthetic unit & regression tests for Step 4.
% Covers all 15 new Step 4 logic cases using small synthetic matrices without
% accessing any dataset or held-out files.

step4Dir = fileparts(mfilename('fullpath'));
repoRoot = fileparts(fileparts(step4Dir));

originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath( ...
    fullfile(repoRoot, 'config'), ...
    fullfile(repoRoot, 'src'), ...
    fullfile(repoRoot, 'experiments', 'step1_roi_ablation'), ...
    fullfile(repoRoot, 'experiments', 'step2_postprocessing'), ...
    fullfile(repoRoot, 'experiments', 'step3_detector_improvement'), ...
    step4Dir);

cfg = defaultConfig();
roiCfg = defaultStep1ROIConfig();
s3Cfg = defaultStep3Config();
s4Cfg = defaultStep4Config();

tests = { ...
    'T01_ConstantImage', @() testConstantImage(roiCfg, s4Cfg); ...
    'T02_NearZeroTextureEnergy', @() testNearZeroTextureEnergy(s4Cfg); ...
    'T03_PeriodicNormalTexture', @() testPeriodicNormalTexture(s3Cfg, s4Cfg); ...
    'T04_WideDisruptedTextureRatio', @() testWideDisruptedTextureRatio(s3Cfg, s4Cfg); ...
    'T05_SmallLocalAnomalyNotErasedByROI', @() testSmallLocalAnomalyNotErased(roiCfg, s4Cfg); ...
    'T06_BoundaryConnectedClassicBg', @() testBoundaryConnectedClassicBg(roiCfg, s4Cfg); ...
    'T07_StripedLowWeaveBorderSeed', @() testStripedLowWeaveBorderSeed(roiCfg, s4Cfg); ...
    'T08_GenuineNearEdgeDefectPreserved', @() testGenuineNearEdgeDefectPreserved(roiCfg, s4Cfg); ...
    'T09_AmbiguousFullHeightFallback', @() testAmbiguousFullHeightFallback(roiCfg, s4Cfg); ...
    'T10_ROITransitionBufferBehavior', @() testROITransitionBufferBehavior(roiCfg, s4Cfg); ...
    'T11_ValidDimensionsAndLogicalROI', @() testValidDimensionsAndLogicalROI(roiCfg, s4Cfg); ...
    'T12_FiniteScoresUnderEdgeCases', @() testFiniteScores(s3Cfg, s4Cfg); ...
    'T13_DeterministicCalibration', @() testDeterministicCalibration(s3Cfg, s4Cfg); ...
    'T14_NoPredictionsOutsideROI_And_PPCompat', @() testNoPredOutsideROI(s3Cfg, s4Cfg); ...
    'T15_GLCMWindowSupportAndDirectional', @() testGLCMWindowSupportAndDirectional(cfg, s4Cfg)};

nTests = size(tests, 1);
passed = false(nTests, 1);
messages = strings(nTests, 1);

fprintf('=== Running Step 4 Synthetic Tests (%d cases) ===\n', nTests);
for k = 1:nTests
    try
        tests{k, 2}();
        passed(k) = true;
        messages(k) = "PASS";
        fprintf('  [PASS] %s\n', tests{k, 1});
    catch ME
        passed(k) = false;
        messages(k) = string(ME.message);
        fprintf('  [FAIL] %s: %s\n', tests{k, 1}, ME.message);
    end
end

results = table(string(tests(:, 1)), passed, messages, ...
    'VariableNames', {'test_name', 'passed', 'message'});
fprintf('Step 4 Synthetic Tests Summary: %d/%d PASSED.\n', nnz(passed), nTests);
assert(all(passed), 'testStep4Synthetic:Failed', '%d of %d Step 4 tests failed.', nnz(~passed), nTests);
end

function W = makeWeave(H, Wcol, py, px, amp, dc)
[X, Y] = meshgrid(0:Wcol - 1, 0:H - 1);
W = min(max(dc + amp * 0.5 * (cos(2 * pi * Y / py) + cos(2 * pi * X / px)), 0), 1);
end

function testConstantImage(roiCfg, s4Cfg)
I = 0.5 * ones(64, 256);
[roi, info] = detectEdgeConnectedROIv2Step4(I, roiCfg, true, s4Cfg.boundaryRefinement);
assert(all(roi(:)) && info.fallbackTriggered, 'Constant image should trigger conservative full-ROI fallback.');
[rat, vROI] = computeRegionalTextureRatioStep4('ratio', I, zeros(size(I)), roi, 16, s4Cfg.regional);
assert(all(isfinite(rat(:))) && max(rat(:)) == 0 && all(vROI(:)));
end

function testNearZeroTextureEnergy(s4Cfg)
rng(42);
I = 0.45 + 1e-7 * randn(64, 128);
per = 1e-7 * randn(64, 128);
roi = true(size(I));
[rat, ~] = computeRegionalTextureRatioStep4('ratio', I, per, roi, 16, s4Cfg.regional);
assert(all(isfinite(rat(:))) && max(rat(:)) < 1e-3, 'Scale floor failed under near-zero texture energy.');
end

function testPeriodicNormalTexture(s3Cfg, s4Cfg)
I = makeWeave(128, 256, 6, 6, 0.16, 0.45);
roi = true(size(I));
fCfg = s3Cfg.fourier; fCfg.tileSizePx = 128;
m = fourierWeaveModel('fit', {I, I}, {roi, roi}, fCfg);
[~, per] = fourierWeaveModel('apply', I, roi, m, fCfg);
[rat, vROI] = computeRegionalTextureRatioStep4('ratio', I, per, roi, 32, s4Cfg.regional);
assert(mean(rat(vROI)) > 0.75, 'Clean periodic texture should have high periodic-to-total ratio.');
end

function testWideDisruptedTextureRatio(s3Cfg, s4Cfg)
rng(42);
I = makeWeave(128, 256, 6, 6, 0.16, 0.45);
% Disrupted interior patch: normal periodic weave replaced by irregular
% non-periodic texture of similar contrast (like a wide broken-pick zone).
I(32:100, 80:190) = min(max(0.45 + 0.06 * randn(69, 111), 0), 1);
roi = true(size(I));
fCfg = s3Cfg.fourier; fCfg.tileSizePx = 128;
Inorm = makeWeave(128, 256, 6, 6, 0.16, 0.45);
m = fourierWeaveModel('fit', {Inorm, Inorm}, {roi, roi}, fCfg);
[~, per] = fourierWeaveModel('apply', I, roi, m, fCfg);
[rat, ~] = computeRegionalTextureRatioStep4('ratio', I, per, roi, 32, s4Cfg.regional);
interiorRat = mean(rat(48:84, 100:170), 'all');
normalRat = mean(rat(10:25, 10:65), 'all');
assert(interiorRat < 0.50 * normalRat, 'Periodic ratio failed to drop inside disrupted weave interior.');
end

function testSmallLocalAnomalyNotErased(roiCfg, s4Cfg)
I = makeWeave(128, 512, 6, 6, 0.12, 0.45);
I(60:64, 80:84) = 0.95;
[roi, info] = detectEdgeConnectedROIv2Step4(I, roiCfg, true, s4Cfg.boundaryRefinement);
assert(info.leftCut == 0 && all(roi(60:64, 80:84), 'all'), 'Localized interior defect must remain in ROI.');
end

function testBoundaryConnectedClassicBg(roiCfg, s4Cfg)
I = makeWeave(128, 512, 6, 6, 0.12, 0.45);
I(:, 1:80) = 0.98; % Flat bright non-fabric background connected to left edge.
[roi, info] = detectEdgeConnectedROIv2Step4(I, roiCfg, true, s4Cfg.boundaryRefinement);
assert(info.leftCut >= 80 && info.leftCut <= 125 && info.leftSeedType == "classic_bg");
assert(all(~roi(:, 1:80), 'all') && all(roi(:, 160:end), 'all'));
end

function testStripedLowWeaveBorderSeed(roiCfg, s4Cfg)
I = makeWeave(128, 512, 6, 6, 0.14, 0.42);
% Add a bright low-micro-weave striped margin on cols 1..70 with hGrad ~ 36%
% of core (above classic bgHGradRatio=0.30, below stripedHGradRatio=0.42).
[X, Y] = meshgrid(1:70, 1:128);
I(:, 1:70) = min(max(0.66 + 0.04 * sin(2 * pi * Y / 36) + 0.025 * cos(2 * pi * X / 6), 0), 1);
[roiOld, infoOld] = detectEdgeConnectedROIv2Step4(I, roiCfg, false, s4Cfg.boundaryRefinement);
[roiNew, infoNew] = detectEdgeConnectedROIv2Step4(I, roiCfg, true, s4Cfg.boundaryRefinement);
assert(infoOld.leftCut == 0 && all(roiOld(:)), 'Baseline ROI should leave striped margin uncut.');
assert(infoNew.leftCut >= 70 && infoNew.leftSeedType == "striped_low_weave", ...
    'Refined ROI should detect symmetric striped low-weave border margin.');
assert(all(~roiNew(:, 1:70), 'all') && all(roiNew(:, 130:end), 'all'));
end

function testGenuineNearEdgeDefectPreserved(roiCfg, s4Cfg)
I = makeWeave(128, 512, 6, 6, 0.14, 0.45);
% Localized bright defect touching left border over only 20% of image height.
I(50:75, 1:40) = 0.95;
[roi, info] = detectEdgeConnectedROIv2Step4(I, roiCfg, true, s4Cfg.boundaryRefinement);
assert(info.leftCut == 0 && all(roi(50:75, 1:40), 'all'), ...
    'Localized near-edge defect must be preserved by 6/8 row-band consensus.');
end

function testAmbiguousFullHeightFallback(roiCfg, s4Cfg)
I = makeWeave(128, 512, 6, 6, 0.14, 0.45);
% Make left 45% flat (exceeds maxTrimFraction = 0.35 -> must fall back safely).
I(:, 1:230) = 0.95;
[roi, info] = detectEdgeConnectedROIv2Step4(I, roiCfg, true, s4Cfg.boundaryRefinement);
assert(info.fallbackTriggered && all(roi(:)), 'Over-wide ambiguous trim must fall back to full ROI.');
end

function testROITransitionBufferBehavior(roiCfg, s4Cfg)
I = makeWeave(128, 512, 6, 6, 0.12, 0.45);
I(:, 1:60) = 0.98;
c0 = roiCfg; c0.transitionMarginPx = 0;
c12 = roiCfg; c12.transitionMarginPx = 12;
c24 = roiCfg; c24.transitionMarginPx = 24;
[~, i0] = detectEdgeConnectedROIv2Step4(I, c0, false, s4Cfg.boundaryRefinement);
[~, i12] = detectEdgeConnectedROIv2Step4(I, c12, false, s4Cfg.boundaryRefinement);
[~, i24] = detectEdgeConnectedROIv2Step4(I, c24, false, s4Cfg.boundaryRefinement);
assert(i12.leftCut - i0.leftCut == 12 && i24.leftCut - i12.leftCut == 12, ...
    'Transition buffer must shift cut cleanly by exact buffer difference.');
end

function testValidDimensionsAndLogicalROI(roiCfg, s4Cfg)
I = makeWeave(256, 3796, 6, 8, 0.12, 0.45);
I(:, 1:100) = 0.98;
[roi, info] = detectEdgeConnectedROIv2Step4(I, roiCfg, true, s4Cfg.boundaryRefinement);
assert(islogical(roi) && isequal(size(roi), [256, 3796]) && info.leftCut >= 100);
end

function testFiniteScores(s3Cfg, s4Cfg)
I = makeWeave(128, 256, 6, 6, 0.14, 0.45);
roi = true(size(I)); roi(:, 1:30) = false;
fCfg = s3Cfg.fourier; fCfg.tileSizePx = 128;
m = fourierWeaveModel('fit', {I}, {roi}, fCfg);
[res, per] = fourierWeaveModel('apply', I, roi, m, fCfg);
item = struct('fabricType', "00", 'I', I, 'roi', roi, ...
    'fourier', struct('residual', res, 'periodic', per));
sp = struct('name', "m", 'mode', "multiscale_min", 'windowSizesPx', [16, 32], 'minAreaPx', 20);
calCache = [item; item; item];
[rMap, ~] = computeRegionalTextureRatioStep4('calibrate', sp, calCache, s4Cfg.regional);
[sc, effROI, fm] = computeRegionalTextureRatioStep4('score', sp, item, rMap.f_00, s4Cfg.regional);
assert(all(isfinite(sc(:))) && all(sc(:) >= 0) && islogical(fm) && isequal(size(sc), size(I)));
assert(all(sc(~effROI) == 0) && ~any(fm(~effROI)));
end

function testDeterministicCalibration(s3Cfg, s4Cfg)
rng(7);
calCache = repmat(struct('fabricType', "00", 'I', [], 'roi', [], 'fourier', struct()), 3, 1);
fCfg = s3Cfg.fourier; fCfg.tileSizePx = 64;
for j = 1:3
    I = makeWeave(64, 128, 6, 6, 0.14, 0.45) + 0.005 * randn(64, 128);
    roi = true(size(I));
    m = fourierWeaveModel('fit', {I}, {roi}, fCfg);
    [res, per] = fourierWeaveModel('apply', I, roi, m, fCfg);
    calCache(j) = struct('fabricType', "00", 'I', I, 'roi', roi, ...
        'fourier', struct('residual', res, 'periodic', per));
end
sp = struct('name', "r1", 'mode', "drop_single", 'windowSizePx', 16, 'minAreaPx', 20);
r1 = computeRegionalTextureRatioStep4('calibrate', sp, calCache, s4Cfg.regional);
r2 = computeRegionalTextureRatioStep4('calibrate', sp, calCache, s4Cfg.regional);
assert(isequal(r1.f_00.threshold, r2.f_00.threshold), 'Regional ratio calibration must be deterministic.');
end

function testNoPredOutsideROI(s3Cfg, s4Cfg)
I = makeWeave(128, 256, 6, 6, 0.14, 0.45);
I(20:100, 1:40) = 0.45; % Extreme disruption strictly outside ROI.
roi = true(size(I)); roi(:, 1:50) = false;
fCfg = s3Cfg.fourier; fCfg.tileSizePx = 128;
m = fourierWeaveModel('fit', {I}, {roi}, fCfg);
[res, per] = fourierWeaveModel('apply', I, roi, m, fCfg);
item = struct('fabricType', "00", 'I', I, 'roi', roi, ...
    'fourier', struct('residual', res, 'periodic', per));
sp = struct('name', "r1", 'mode', "drop_single", 'windowSizePx', 16, 'minAreaPx', 20);
rMap = computeRegionalTextureRatioStep4('calibrate', sp, [item; item], s4Cfg.regional);
[sc, effROI, fm] = computeRegionalTextureRatioStep4('score', sp, item, rMap.f_00, s4Cfg.regional);
assert(~any(fm(~effROI)) && all(sc(~effROI) == 0));
% Compatibility with postprocessStep2.
pp = s3Cfg.fixedPostprocessing;
[fm2, ~] = postprocessStep2(sc, rMap.f_00.threshold, effROI, pp);
assert(islogical(fm2) && ~any(fm2(~effROI)));
end

function testGLCMWindowSupportAndDirectional(cfg, s4Cfg)
I = makeWeave(96, 160, 6, 6, 0.14, 0.45);
I(:, 1:25) = 1.0; % Bright border outside ROI.
roi = true(size(I)); roi(:, 1:30) = false;
item = struct('fabricType', "00", 'I', I, 'roi', roi);
sp = struct('name', "dir", 'mode', "dir_w16", 'fixedThreshold', []);
rMap = runGLCMStep4('calibrate', sp, [item; item], cfg, s4Cfg.glcm);
assert(numel(rMap.f_00.mean) == 8 && numel(rMap.f_00.std) == 8, ...
    'Directional GLCM must preserve 8 separate H/V features.');
s3 = defaultStep3Config();
[sc, effROI, ~, fm] = runGLCMStep4('detect', sp, item, rMap.f_00, cfg, s4Cfg.glcm, s3.fixedPostprocessing);
assert(all(effROI(~roi) == false) && all(sc(~effROI) == 0) && ~any(fm(~effROI)), ...
    'GLCM windows must respect 100%-in-ROI support and never predict outside ROI.');
end
