function testStep2Synthetic()
%TESTSTEP2SYNTHETIC Isolated synthetic unit & regression tests for Step 2.
% Uses only small in-memory matrices; never touches real dataset files.

scriptDir = fileparts(mfilename('fullpath'));
repoRoot = fileparts(fileparts(scriptDir));
originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(repoRoot, 'config'), fullfile(repoRoot, 'src'), scriptDir);

cfg = defaultConfig();
H = 48;
W = 96;
fullROI = true(H, W);
thr = 0.10;

% 1. Empty prediction mask.
zeroScore = zeros(H, W);
pp0 = defaultStep2Config('orig', 'test');
[m1, d1] = postprocessStep2(zeroScore, thr, fullROI, pp0);
assert(islogical(m1) && isequal(size(m1), [H, W]) && ~any(m1(:)), ...
    'Test 1 failed: empty score should produce empty logical mask.');
assert(d1.totalComponentsBeforeFilter == 0 && d1.componentsRejected == 0);
fprintf('PASS 01: Empty prediction mask\n');

% 2. Fully foreground prediction mask.
highScore = 0.25 * ones(H, W);
[m2, ~] = postprocessStep2(highScore, thr, fullROI, pp0);
assert(islogical(m2) && isequal(size(m2), [H, W]) && all(m2(:)), ...
    'Test 2 failed: full foreground should remain fully foreground.');
fprintf('PASS 02: Fully foreground prediction mask\n');

% 3 & 4. Small strong component retention vs small weak component rejection.
score3 = zeros(H, W);
score3(10:12, 10:12) = 0.16; % 9 px, peakRatio = 1.60 (strong)
score3(10:12, 40:42) = 0.11; % 9 px, peakRatio = 1.10 (weak)
ppConf = defaultStep2Config('conf', 'test');
ppConf.openingRadiusPx = 0;
ppConf.closingRadiusPx = 0;
ppConf.useConfidenceFilter = true;
ppConf.standardMinAreaPx = 20;
ppConf.smallMinAreaPx = 6;
ppConf.strongPeakRatio = 1.35;
[m3, d3] = postprocessStep2(score3, thr, fullROI, ppConf);
assert(nnz(m3(10:12, 10:12)) == 9, 'Test 3 failed: small strong component was dropped.');
assert(nnz(m3(10:12, 40:42)) == 0, 'Test 4 failed: small weak component was kept.');
assert(d3.smallComponentsRetained == 1 && d3.componentsRejected == 1);
fprintf('PASS 03-04: Small strong component retained, small weak component rejected\n');

% 5. Large component retention under confidence rule even with modest peakRatio.
score5 = zeros(H, W);
score5(20:24, 20:24) = 0.105; % 25 px >= 20, peakRatio = 1.05 < 1.35
[m5, ~] = postprocessStep2(score5, thr, fullROI, ppConf);
assert(nnz(m5(20:24, 20:24)) == 25, 'Test 5 failed: large component should be retained.');
fprintf('PASS 05: Large component retained under standardMinArea rule\n');

% 6. Minimum-area threshold boundary conditions (19 px rejected, 20 px kept; minArea=0 keeps all).
score6 = zeros(H, W);
score6(5:8, 5:9) = 0.15;     % 4x5 = 20 px
score6(20:23, 5:9) = 0.15;
score6(20, 5) = 0;           % 19 px
ppBound = defaultStep2Config('bound', 'test');
ppBound.openingRadiusPx = 0;
ppBound.closingRadiusPx = 0;
ppBound.minAreaPx = 20;
[m6a, ~] = postprocessStep2(score6, thr, fullROI, ppBound);
assert(nnz(m6a(5:8, 5:9)) == 20 && nnz(m6a(20:23, 5:9)) == 0, ...
    'Test 6a failed: exact 20 vs 19 px boundary violated.');
ppBound.minAreaPx = 0;
[m6b, ~] = postprocessStep2(score6, thr, fullROI, ppBound);
assert(nnz(m6b) == 39, 'Test 6b failed: minArea=0 must disable component removal.');
fprintf('PASS 06: Minimum-area boundary conditions (19 vs 20 px, and minArea=0)\n');

% 7. Thin connected line preservation when opening=0 vs erasure when opening=1.
score7 = zeros(H, W);
score7(20, 10:34) = 0.15; % 1-px thick horizontal line, length 25 px
ppNoOpen = defaultStep2Config('noOpen', 'test');
ppNoOpen.openingRadiusPx = 0;
ppNoOpen.closingRadiusPx = 0;
ppNoOpen.minAreaPx = 20;
[m7a, ~] = postprocessStep2(score7, thr, fullROI, pp0);
[m7b, ~] = postprocessStep2(score7, thr, fullROI, ppNoOpen);
assert(nnz(m7a) == 0 && nnz(m7b) == 25, ...
    'Test 7 failed: opening=1 should erase 1-px line while opening=0 preserves it.');
fprintf('PASS 07: Thin connected line preservation verified\n');

% 8. Fragmented high-confidence regions reconnected via closing or hysteresis.
score8 = zeros(H, W);
score8(20:22, 10:14) = 0.15; % 15 px (3 rows tall)
score8(20:22, 17:21) = 0.15; % 15 px, separated by 2-px gap (cols 15..16)
score8(20:22, 15:16) = 0.085; % bridge at 0.85 * T
ppFragClose = defaultStep2Config('fragClose', 'test');
ppFragClose.openingRadiusPx = 0;
ppFragClose.closingRadiusPx = 2;
ppFragClose.minAreaPx = 20;
[m8a, ~] = postprocessStep2(score8, thr, fullROI, ppFragClose);
cc8a = bwconncomp(m8a, 8);
assert(cc8a.NumObjects == 1 && nnz(m8a(20:22, 10:21)) >= 30, ...
    'Test 8a failed: closing did not reconnect fragmented high-confidence regions.');
ppFragHyst = defaultStep2Config('fragHyst', 'test');
ppFragHyst.openingRadiusPx = 0;
ppFragHyst.closingRadiusPx = 0;
ppFragHyst.minAreaPx = 20;
ppFragHyst.useHysteresis = true;
ppFragHyst.highMultiplier = 1.00;
ppFragHyst.lowMultiplier = 0.80;
[m8b, ~] = postprocessStep2(score8, thr, fullROI, ppFragHyst);
cc8b = bwconncomp(m8b, 8);
assert(cc8b.NumObjects == 1 && nnz(m8b(20:22, 10:21)) == 36, ...
    'Test 8b failed: hysteresis did not reconnect fragmented regions across bridge.');
fprintf('PASS 08: Fragmented high-confidence regions reconnected (closing & hysteresis)\n');

% 9 & 10. Hysteresis seed growth + low-confidence region without seed rejected.
score9 = zeros(H, W);
score9(10:12, 10:12) = 0.12; % High seed >= 1.00*T (9 px)
score9(10:12, 13:16) = 0.085; % Connected support >= 0.80*T (12 px -> total 21 px)
score9(30:35, 30:35) = 0.090; % Large low-only island (36 px) with NO high seed!
ppHyst = defaultStep2Config('hyst', 'test');
ppHyst.openingRadiusPx = 0;
ppHyst.closingRadiusPx = 0;
ppHyst.minAreaPx = 20;
ppHyst.useHysteresis = true;
ppHyst.highMultiplier = 1.00;
ppHyst.lowMultiplier = 0.80;
[m9, d9] = postprocessStep2(score9, thr, fullROI, ppHyst);
assert(nnz(m9(10:12, 10:16)) == 21 && d9.hysteresisAddedPx == 12 && d9.hysteresisRetainedRawPx == 9, ...
    'Test 9 failed: hysteresis seed growth mismatch.');
assert(nnz(m9(30:35, 30:35)) == 0, ...
    'Test 10 failed: low-confidence region without high seed must be rejected.');
fprintf('PASS 09-10: Hysteresis seed growth and unseeded low-region rejection\n');

% 11. Prevention of hysteresis/closing growth outside effectiveROI.
roi11 = true(H, W);
roi11(:, 1:20) = false; % Left 20 cols excluded from ROI
score11 = zeros(H, W);
score11(10:15, 21:25) = 0.20; % Seed inside ROI right next to border
score11(10:15, 10:20) = 0.095; % Support outside ROI
[m11, ~] = postprocessStep2(score11, thr, roi11, ppHyst);
assert(~any(m11(~roi11)), 'Test 11 failed: mask grew outside effectiveROI.');
fprintf('PASS 11: Strict ROI containment under hysteresis and morphology\n');

% 12. Correct 8-connected component behavior (diagonal pixels belong to 1 component).
score12 = zeros(H, W);
for k = 0:5
    score12(10 + k, 10 + k) = 0.16; % 6 diagonally connected pixels
end
[m12, d12] = postprocessStep2(score12, thr, fullROI, ppConf);
assert(d12.totalComponentsBeforeFilter == 1 && nnz(m12) == 6, ...
    'Test 12 failed: 8-connected diagonal component not grouped as 1 component.');
fprintf('PASS 12: 8-connected diagonal component behavior verified\n');

% 13. Zero / near-zero calibrated threshold handling (no NaN/Inf, zero pixels stay false).
score13 = zeros(H, W);
score13(10:14, 10:14) = 0.05;
[m13a, d13a] = postprocessStep2(score13, 0, fullROI, ppConf);
[m13b, ~] = postprocessStep2(score13, 0, fullROI, ppHyst);
assert(nnz(m13a) == 25 && nnz(m13b) == 25 && all(isfinite(d13a.compPeakRatios)), ...
    'Test 13 failed: zero threshold handling error.');
fprintf('PASS 13: Zero/near-zero calibrated threshold handled safely\n');

% 14, 15, 16. Valid logical type, exact dimensions, deterministic output.
rng(7, 'twister');
score14 = 0.2 * rand(37, 83);
roi14 = true(37, 83);
roi14(:, 1:10) = false;
[m14a, ~] = postprocessStep2(score14, thr, roi14, ppConf);
[m14b, ~] = postprocessStep2(score14, thr, roi14, ppConf);
assert(islogical(m14a) && isequal(size(m14a), [37, 83]) && isequal(m14a, m14b), ...
    'Test 14-16 failed: type, dimension, or determinism error.');
fprintf('PASS 14-16: Logical type, preserved dimensions, deterministic output\n');

% 17. Manually verifiable component-score calculations (peakRatio & meanRatio).
score17 = zeros(H, W);
score17(10:11, 10:12) = 0.12; % 5 pixels at 0.12
score17(10, 10) = 0.24;       % 1 pixel at 0.24 -> mean = (5*0.12+0.24)/6 = 0.14
[~, d17] = postprocessStep2(score17, 0.10, fullROI, ppConf);
assert(d17.totalComponentsBeforeFilter == 1 && d17.compAreas(1) == 6, 'Test 17 area mismatch.');
assert(abs(d17.compPeakRatios(1) - 2.40) < 1e-12 && abs(d17.compMeanRatios(1) - 1.40) < 1e-12, ...
    'Test 17 failed: manual peakRatio/meanRatio mismatch.');
fprintf('PASS 17: Manually verified component peakRatio=2.40 and meanRatio=1.40\n');

% 18. Exact reproduction of production postprocessMask() when experimental features are disabled.
rng(42, 'twister');
score18 = 0.15 * rand(64, 128);
score18(20:26, 40:48) = 0.18;
score18(30:32, 80:84) = 0.14;
roi18 = true(64, 128);
roi18(:, 1:12) = false;
rawProd = (score18 > thr) & roi18;
expectedProd = postprocessMask(rawProd, cfg) & roi18;
[actualStep2, ~] = postprocessStep2(score18, thr, roi18, pp0);
assert(isequal(actualStep2, expectedProd), ...
    'Test 18 failed: P0 did not reproduce production postprocessMask bit-for-bit.');
fprintf('PASS 18: Exact reproduction of production postprocessMask verified\n');

fprintf('ALL 18 STEP 2 SYNTHETIC TESTS PASSED.\n');
end
