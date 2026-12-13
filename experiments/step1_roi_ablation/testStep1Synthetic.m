function testStep1Synthetic()
%TESTSTEP1SYNTHETIC Isolated synthetic unit and regression tests for Step 1.
% Uses only in-memory and temporary synthetic data; never accesses real dataset files.

scriptDir = fileparts(mfilename('fullpath'));
repoRoot = fileparts(fileparts(scriptDir));
originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(repoRoot, 'config'), ...
    fullfile(repoRoot, 'src'), ...
    fullfile(repoRoot, 'experiments'), ...
    scriptDir);

roiCfg = defaultStep1ROIConfig();
cfg = defaultConfig();

% Helper to create synthetic periodic woven texture in [0, 1].
H = 256;
W = 1024;
baseTex = makeSyntheticWeave(H, W);

% 1. Fully textured image without background -> keep 100%.
[roi1, info1] = detectEdgeConnectedROI(baseTex, roiCfg);
assert(islogical(roi1) && isequal(size(roi1), [H, W]), 'Test 1: invalid mask type/size.');
assert(all(roi1(:)) && info1.leftCut == 0 && info1.rightCut == 0, ...
    'Test 1 failed: fully textured image was trimmed.');
fprintf('PASS 01: Fully textured image without background\n');

% 2. Uniform left-side background -> trim left only, keep right intact.
img2 = baseTex;
img2(:, 1:180) = 1.0;
[roi2, info2] = detectEdgeConnectedROI(img2, roiCfg);
assert(info2.leftCut >= 180 && info2.leftCut <= 240 && info2.rightCut == 0, ...
    'Test 2 failed: unexpected left cut (%d, right %d).', info2.leftCut, info2.rightCut);
assert(all(roi2(:, 260:end), 'all'), 'Test 2 failed: interior trimmed.');
fprintf('PASS 02: Uniform left-side background (leftCut=%d)\n', info2.leftCut);

% 3. Uniform right-side background -> trim right only, keep left intact.
img3 = baseTex;
img3(:, W - 159:W) = 0.98;
[~, info3] = detectEdgeConnectedROI(img3, roiCfg);
assert(info3.leftCut == 0 && info3.rightCut >= 160 && info3.rightCut <= 220, ...
    'Test 3 failed: unexpected right cut (left %d, right %d).', info3.leftCut, info3.rightCut);
fprintf('PASS 03: Uniform right-side background (rightCut=%d)\n', info3.rightCut);

% 4. Textured / horizontally streaked non-fabric left background -> trimmed cleanly.
img4 = baseTex;
rng(11, 'twister');
streaks = 0.35 + 0.015 * repmat(sin(linspace(0, 12*pi, H))', 1, 200) + 0.003 * randn(H, 200);
img4(:, 1:200) = min(max(streaks, 0), 1);
[~, info4] = detectEdgeConnectedROI(img4, roiCfg);
assert(info4.leftCut >= 195 && info4.leftCut <= 260 && info4.rightCut == 0, ...
    'Test 4 failed: streaked background cut=%d.', info4.leftCut);
fprintf('PASS 04: Streaked/low-weave left background (leftCut=%d)\n', info4.leftCut);

% 5. Localized near-edge defect (inside cols 40..80, rows 90..120) -> NOT clipped.
img5 = baseTex;
img5(90:120, 40:80) = 0.12; % Dark knot-like defect near left border.
[roi5, info5] = detectEdgeConnectedROI(img5, roiCfg);
assert(info5.leftCut == 0 && all(roi5(90:120, 40:80), 'all'), ...
    'Test 5 failed: localized near-edge defect was clipped (leftCut=%d).', info5.leftCut);
fprintf('PASS 05: Localized near-edge defect preserved\n');

% 6. Genuine interior low-texture region (cols 240..320) -> NOT clipped.
img6 = baseTex;
img6(:, 240:320) = 0.50; % Full-height smooth defect disconnected from border.
[roi6, info6] = detectEdgeConnectedROI(img6, roiCfg);
assert(info6.leftCut == 0 && info6.rightCut == 0 && all(roi6(:, 240:320), 'all'), ...
    'Test 6 failed: interior low-texture region was clipped.');
fprintf('PASS 06: Interior low-texture region preserved\n');

% 7. Full-height edge-related anomaly (no background at col 1, narrow dark vertical line at col 30).
img7 = baseTex;
img7(:, 28:34) = 0.10;
[roi7, info7] = detectEdgeConnectedROI(img7, roiCfg);
assert(info7.leftCut == 0 && all(roi7(:, 28:34), 'all'), ...
    'Test 7 failed: edge-adjacent vertical anomaly without background was clipped.');
fprintf('PASS 07: Full-height edge-related anomaly preserved\n');

% 8. Ambiguous ROI decisions -> conservative fallback to full image.
img8a = 0.5 * ones(H, W); % Uniform core.
[roi8a, info8a] = detectEdgeConnectedROI(img8a, roiCfg);
assert(all(roi8a(:)) && info8a.fallbackTriggered, ...
    'Test 8a failed: uniform image should fall back to full ROI.');

img8b = baseTex;
img8b(:, 1:round(0.42 * W)) = 1.0; % Exceeds maxTrimFraction (0.35).
[roi8b, info8b] = detectEdgeConnectedROI(img8b, roiCfg);
assert(all(roi8b(:)) && info8b.fallbackTriggered, ...
    'Test 8b failed: excessive margin should trigger conservative fallback.');
fprintf('PASS 08: Ambiguous ROI cases fall back conservatively\n');

% 9 & 10. Nonstandard width (256 x 3796) + logical type & exact dimensions.
Wns = 3796;
img9 = makeSyntheticWeave(H, Wns);
img9(:, 1:120) = 1.0;
[roi9, info9] = detectEdgeConnectedROI(img9, roiCfg);
assert(islogical(roi9) && isequal(size(roi9), [H, Wns]), ...
    'Test 9/10 failed: nonstandard width mask size mismatch.');
assert(info9.leftCut >= 120 && info9.rightCut == 0 && all(roi9(:, end - 50:end), 'all'), ...
    'Test 9/10 failed: trailing columns on 3796-wide image not preserved.');
fprintf('PASS 09-10: Nonstandard width 256x3796 and mask type/dimensions\n');

% 11, 12, 13. Robust calibration with extreme outlier, zero/near-zero MAD, and repeatability.
tmpDir = tempname;
mkdir(tmpDir);
guard = onCleanup(@() rmdir(tmpDir, 's'));
mkdir(fullfile(tmpDir, 'syn'));

calIds = strings(8, 1);
calPaths = strings(8, 1);
for j = 1:8
    calIds(j) = string(sprintf('%04d_000_00', j));
    calPaths(j) = string(fullfile('syn', sprintf('%04d_000_00.png', j)));
    rng(100 + j, 'twister');
    synImg = makeSyntheticWeave(128, 512) + 0.005 * randn(128, 512);
    if j == 8
        % Inject one extreme localized outlier normal observation.
        synImg(40:75, 220:260) = 0.0;
    end
    synImg = uint8(round(255 * min(max(synImg, 0), 1)));
    imwrite(synImg, fullfile(tmpDir, calPaths(j)));
end
calTbl = table(calIds, calPaths, repmat("", 8, 1), repmat("00", 8, 1), ...
    zeros(8, 1), repmat("dev", 8, 1), ...
    'VariableNames', {'image_id','image_path','mask_path','fabric_type','is_defective','split'});

[refOrig, ~, ~] = calibrateStep1(calTbl, tmpDir, 'improved', 'edge_connected', 'original', cfg, roiCfg);
[refRob1, ~, ~] = calibrateStep1(calTbl, tmpDir, 'improved', 'edge_connected', 'robust', cfg, roiCfg);
[refRob2, ~, ~] = calibrateStep1(calTbl, tmpDir, 'improved', 'edge_connected', 'robust', cfg, roiCfg);

assert(refRob1.model.threshold < refOrig.model.threshold, ...
    'Test 11 failed: robust threshold (%.5f) should resist outlier vs pooled (%.5f).', ...
    refRob1.model.threshold, refOrig.model.threshold);
assert(isequal(refRob1.model.threshold, refRob2.model.threshold), ...
    'Test 13 failed: robust calibration is not repeatable.');
fprintf('PASS 11 & 13: Robust calibration resists outlier (rob=%.4f < orig=%.4f) and is repeatable\n', ...
    refRob1.model.threshold, refOrig.model.threshold);

% Test 12: Zero-MAD stability (8 identical constant-textured images) for DoG, Gabor, GLCM.
calZeroPaths = strings(8, 1);
constImg = uint8(round(255 * 0.5 * ones(128, 256)));
for j = 1:8
    calZeroPaths(j) = string(fullfile('syn', sprintf('const_%d.png', j)));
    imwrite(constImg, fullfile(tmpDir, calZeroPaths(j)));
end
calZero = calTbl;
calZero.image_path = calZeroPaths;
for mName = ["improved", "gabor", "glcm"]
    [rZ, ~, ~] = calibrateStep1(calZero, tmpDir, char(mName), 'original', 'robust', cfg, roiCfg);
    if mName == "improved"
        assert(isfinite(rZ.model.threshold) && rZ.model.threshold > 0, ...
            'Test 12 failed for improved.');
    else
        assert(all(isfinite(rZ.model.mean)) && all(isfinite(rZ.model.std)) && all(rZ.model.std > 0), ...
            'Test 12 failed for %s: scale floor must keep scale strictly positive.', mName);
    end
end
fprintf('PASS 12: Zero/near-zero MAD scale floors verified for DoG, Gabor, GLCM\n');

% 14 & 15. Manually verifiable ROI safety, 1-to-1 region matching, area and spatial FP metrics.
effROI = true(40, 600);
effROI(:, 1:15) = false;    % Excludes cols 10..15 of Comp 1 -> 10*6 = 60 px excluded, 40 retained

% Construct an exact 1-to-1 test where ONE pred touches TWO GT components both with IoU >= 0.10:
gt2 = false(40, 600);
gt2(10:19, 10:19) = true;   % Comp 1: 100 px (cols 10..19)
gt2(10:19, 25:34) = true;   % Comp 2: 100 px (cols 25..34)
pred2 = false(40, 600);
pred2(10:19, 15:29) = true; % 10x15 = 150 px: overlaps Comp 1 by 50 (IoU=50/200=0.25) AND Comp 2 by 50 (IoU=50/200=0.25)
pred2(1:10, 550:559) = true; % Second unmatched FP component outside 512: 100 px
transMask = false(40, 600);
transMask(:, 16:30) = true;

rec = evaluateMetricsStep1(pred2, pred2, gt2, effROI, transMask, true, 0.10);
assert(rec.gtPx == 200 && rec.excludedGtPx == 60 && rec.retainedGtPx == 140, ...
    'Test 14 failed: ROI accounting mismatch.');
assert(rec.gtCompCount == 2 && rec.gtCompPartiallyExcluded == 1 && rec.gtCompCompletelyErased == 0, ...
    'Test 14 failed: component ROI accounting mismatch.');
assert(rec.TP == 100 && rec.FP == 150 && rec.FN == 100, ...
    'Test 15 failed: TP=%d FP=%d FN=%d.', rec.TP, rec.FP, rec.FN);
assert(abs(rec.f1 - (200 / 450)) < 1e-12 && abs(rec.iou - (100 / 350)) < 1e-12, ...
    'Test 15 failed: F1/IoU formula mismatch.');
assert(rec.legacyRegionsHit1Px == 2 && rec.matchedGtRegions1to1 == 1 && rec.unmatchedPredRegions == 1, ...
    'Test 15 failed: 1-to-1 matching must match at most 1 GT per predicted component (got %d).', ...
    rec.matchedGtRegions1to1);
assert(rec.predictedPx == 250 && rec.signedAreaErrorPx == 50 && rec.absAreaErrorPx == 50 && rec.within25Pct, ...
    'Test 15 failed: area metrics mismatch.');
assert(rec.fpFirst512Px == 50 && rec.fpOutside512Px == 100 && rec.fpTransitionBandPx == 50, ...
    'Test 15 failed: spatial FP counts mismatch (first512=%d, out=%d, trans=%d).', ...
    rec.fpFirst512Px, rec.fpOutside512Px, rec.fpTransitionBandPx);
fprintf('PASS 14-15: Effective ROI accounting and manually verified metrics (including 1-to-1 matching)\n');

fprintf('ALL STEP 1 SYNTHETIC TESTS PASSED.\n');
end

function img = makeSyntheticWeave(H, W)
%MAKESYNTHETICWEAVE Generate a regular periodic woven texture in [0, 1].

[X, Y] = meshgrid(1:W, 1:H);
img = 0.48 + 0.05 * sin(2 * pi * X / 8) + 0.04 * sin(2 * pi * Y / 6);
img = min(max(img, 0), 1);
end
