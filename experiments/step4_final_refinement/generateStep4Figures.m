function figPaths = generateStep4Figures( ...
    evalCacheB24, evalCacheE03, refRMS_B24, refRMS_E03, refR5, specHybRMS, specR5, ...
    refGLCM32, refGLCM16, summaryTbl, robTbl, ppConfC8, ppP1, cfg, roiCfgBase, s3Cfg, s4Cfg, figuresDir)
%GENERATESTEP4FIGURES Generate focused diagnostic PNG figures for Step 4.
% Covers large-defect periodic ratio scores (success + failure), ROI buffer
% & retained/excluded GT, Fabric 01 boundary artifacts, small-defect &
% normal-alarm comparison, GLCM refinement comparison, and final candidate
% multi-seed trade-offs.

if ~isfolder(figuresDir)
    mkdir(figuresDir);
end
figPaths = strings(0, 1);

% 1. Large-defect periodic-to-total ratio (0102 success vs 0075 & 0025 failure).
p1 = fullfile(figuresDir, 'fig01_large_defect_periodic_ratio.png');
plotLargeDefectRatio(evalCacheB24, refR5, specR5, s4Cfg.regional, p1);
figPaths(end + 1, 1) = string(p1);

% 2. ROI transition buffer [0, 12, 24] on partially excluded Fabric 03 images.
p2 = fullfile(figuresDir, 'fig02_roi_buffer_gt_retention.png');
plotROIBufferComparison(evalCacheB24, roiCfgBase, s4Cfg.boundaryRefinement, p2);
figPaths(end + 1, 1) = string(p2);

% 3. Fabric 01 boundary-artifact refinement (Step 1 ROI vs Step 4 Refined ROI).
p3 = fullfile(figuresDir, 'fig03_fabric01_boundary_refinement.png');
plotFabric01BoundaryComparison(evalCacheB24, evalCacheE03, refRMS_B24, refRMS_E03, specHybRMS, ppConfC8, s3Cfg, p3);
figPaths(end + 1, 1) = string(p3);

% 4. Small-defect preservation & normal-alarm comparison across final candidates.
p4 = fullfile(figuresDir, 'fig04_small_defects_and_normal_alarms.png');
plotSmallAndNormal(evalCacheE03, refRMS_E03, specHybRMS, ppConfC8, ppP1, s3Cfg, p4);
figPaths(end + 1, 1) = string(p4);

% 5. Limited GLCM comparison (W32 fixed z=3 vs W16 normal-max calibrated).
p5 = fullfile(figuresDir, 'fig05_glcm_refinement_comparison.png');
plotGLCMComparison(evalCacheB24, refGLCM32, refGLCM16, cfg, s4Cfg.glcm, ppP1, p5);
figPaths(end + 1, 1) = string(p5);

% 6. Final candidate trade-offs & 5-seed robustness summary.
p6 = fullfile(figuresDir, 'fig06_final_candidates_and_robustness.png');
plotFinalTradeoffsAndRobustness(summaryTbl, robTbl, p6);
figPaths(end + 1, 1) = string(p6);
end

function item = getItem(cache, id)
idx = find([cache.image_id] == string(id), 1);
assert(~isempty(idx), 'generateStep4Figures:MissingID', 'Missing %s.', id);
item = cache(idx);
end

function plotLargeDefectRatio(evalCache, refR5, specR5, regCfg, outPath)
ids = ["0102_010_03", "0075_010_03", "0025_019_02"];
labels = ["0102_010_03 (Success: 12,300 TP, 0 FP)", ...
    "0075_010_03 (Missed Large 010)", ...
    "0025_019_02 (Failure: Weave-Skew FP)"];
fig = figure('Visible', 'off', 'Color', 'white', 'Position', [40 40 1500 760]);
cleanup = onCleanup(@() close(fig));
tl = tiledlayout(fig, numel(ids), 3, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, 'E01 Periodic-to-Total Texture Ratio (W=64, ImgNorm, Min400): Success & Failure Modes', 'FontWeight', 'bold');

for r = 1:numel(ids)
    item = getItem(evalCache, ids(r));
    fRef = refR5.(char("f_" + item.fabricType));
    [sc, ~, fm] = computeRegionalTextureRatioStep4('score', specR5, item, fRef, regCfg);
    pm = evaluateMetrics(fm, item.gt);

    ax = nexttile(tl);
    imagesc(ax, item.I); axis(ax, 'off'); colormap(ax, gray(256)); clim(ax, [0 1]);
    title(ax, labels(r), 'Interpreter', 'none');

    ax = nexttile(tl);
    imagesc(ax, sc / max(fRef.threshold, 1e-12)); axis(ax, 'off');
    colormap(ax, parula(256)); clim(ax, [0 2.0]); colorbar(ax);
    title(ax, 'Normalized Ratio-Drop Score (S / T)');

    ax = nexttile(tl);
    image(ax, makeOverlay(item.I, fm, item.gt)); axis(ax, 'off');
    title(ax, sprintf('TP=%d FP=%d IoU=%.3f (TP=G, FP=R, FN=B)', pm.TP, pm.FP, pm.iou));
end
exportgraphics(fig, outPath, 'Resolution', 130);
end

function plotROIBufferComparison(evalCache, roiCfgBase, boundCfg, outPath)
ids = ["0075_010_03", "0102_010_03"];
fig = figure('Visible', 'off', 'Color', 'white', 'Position', [40 40 1400 620]);
cleanup = onCleanup(@() close(fig));
tl = tiledlayout(fig, numel(ids), 3, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, 'E02 ROI Transition Buffer Comparison on Fabric 03 Partial-GT Cases (Blue=GT, Yellow/Cyan/Red=Buf 0/12/24 Cuts)', 'FontWeight', 'bold');

for r = 1:numel(ids)
    item = getItem(evalCache, ids(r));
    bufs = [0, 12, 24];
    cuts = zeros(1, 3);
    excs = zeros(1, 3);
    for b = 1:3
        rc = roiCfgBase; rc.transitionMarginPx = bufs(b);
        [roiB, infoB] = detectEdgeConnectedROIv2Step4(item.I, rc, false, boundCfg);
        cuts(b) = infoB.leftCut;
        excs(b) = nnz(item.gt & ~roiB);
    end
    c1 = max(1, cuts(1) - 120);
    c2 = min(size(item.I, 2), cuts(3) + 260);
    cc = c1:c2;

    for b = 1:3
        rc = roiCfgBase; rc.transitionMarginPx = bufs(b);
        [roiB, ~] = detectEdgeConnectedROIv2Step4(item.I, rc, false, boundCfg);
        ax = nexttile(tl);
        ov = makeROIGTOverlay(item.I(:, cc), roiB(:, cc), item.gt(:, cc));
        image(ax, ov); axis(ax, 'off');
        xline(ax, cuts(b) - c1 + 1, '--y', 'LineWidth', 1.4);
        title(ax, sprintf('%s | Buf=%d px (Cut=%d)\nExcluded GT=%d / %d px', ...
            ids(r), bufs(b), cuts(b), excs(b), nnz(item.gt)), 'Interpreter', 'none');
    end
end
exportgraphics(fig, outPath, 'Resolution', 130);
end

function plotFabric01BoundaryComparison(evalB24, evalE03, refB24, refE03, specHyb, ppC8, s3Cfg, outPath)
ids = ["0004_002_01", "0006_002_01", "0089_002_01"];
fig = figure('Visible', 'off', 'Color', 'white', 'Position', [40 40 1500 720]);
cleanup = onCleanup(@() close(fig));
tl = tiledlayout(fig, numel(ids), 2, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, 'E03 Fabric 01 Left-Boundary Artifact Refinement (Columns 1..900): Step 1 ROI vs. Step 4 Symmetric Striped-Margin Seed', 'FontWeight', 'bold');

for r = 1:numel(ids)
    it0 = getItem(evalB24, ids(r));
    it1 = getItem(evalE03, ids(r));
    fk = char("f_" + it0.fabricType);

    [sc0, roi0] = computeStep3Score(specHyb, it0.I, it0.roi, refB24.(fk), s3Cfg, it0.fourier);
    [fm0, ~] = postprocessStep2(sc0, refB24.(fk).threshold, roi0, ppC8);
    pm0 = evaluateMetrics(fm0, it0.gt);

    [sc1, roi1] = computeStep3Score(specHyb, it1.I, it1.roi, refE03.(fk), s3Cfg, it1.fourier);
    [fm1, ~] = postprocessStep2(sc1, refE03.(fk).threshold, roi1, ppC8);
    pm1 = evaluateMetrics(fm1, it1.gt);

    cc = 1:min(900, size(it0.I, 2));
    ax = nexttile(tl);
    image(ax, makeOverlay(it0.I(:, cc), fm0(:, cc), it0.gt(:, cc))); axis(ax, 'off');
    title(ax, sprintf('%s | Step 1 ROI (Cut=%d)\nTP=%d FP=%d (First512 FP=%d)', ...
        ids(r), it0.roiInfo.leftCut, pm0.TP, pm0.FP, nnz(fm0(:, 1:512) & ~it0.gt(:, 1:512))), 'Interpreter', 'none');

    ax = nexttile(tl);
    image(ax, makeOverlay(it1.I(:, cc), fm1(:, cc), it1.gt(:, cc))); axis(ax, 'off');
    xline(ax, it1.roiInfo.leftCut, '--y', 'LineWidth', 1.5);
    title(ax, sprintf('%s | Step 4 Refined ROI (Cut=%d, ExcGT=%d)\nTP=%d FP=%d (First512 FP=%d)', ...
        ids(r), it1.roiInfo.leftCut, nnz(it1.gt & ~roi1), pm1.TP, pm1.FP, ...
        nnz(fm1(:, 1:512) & ~it1.gt(:, 1:512))), 'Interpreter', 'none');
end
exportgraphics(fig, outPath, 'Resolution', 130);
end

function plotSmallAndNormal(evalE03, refRMS, specHyb, ppC8, ppP1, s3Cfg, outPath)
ids = ["0032_019_02", "0109_025_03", "0002_000_02", "0006_000_05"];
fig = figure('Visible', 'off', 'Color', 'white', 'Position', [40 40 1500 780]);
cleanup = onCleanup(@() close(fig));
tl = tiledlayout(fig, numel(ids), 3, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, 'E04 Small-Defect Recovery vs. Normal-Alarm Behavior (Hybrid RMS + Step 4 ROI: ConfC8 vs. P1 Min20)', 'FontWeight', 'bold');

for r = 1:numel(ids)
    it = getItem(evalE03, ids(r));
    fk = char("f_" + it.fabricType);
    [sc, roi] = computeStep3Score(specHyb, it.I, it.roi, refRMS.(fk), s3Cfg, it.fourier);
    [fmC8, ~] = postprocessStep2(sc, refRMS.(fk).threshold, roi, ppC8);
    [fmP1, ~] = postprocessStep2(sc, refRMS.(fk).threshold, roi, ppP1);
    pmC8 = evaluateMetrics(fmC8, it.gt);
    pmP1 = evaluateMetrics(fmP1, it.gt);

    if any(it.gt(:))
        [yy, xx] = find(it.gt);
        rr = max(1, round(median(yy)) - 45):min(size(it.I, 1), round(median(yy)) + 45);
        cc = max(1, round(median(xx)) - 75):min(size(it.I, 2), round(median(xx)) + 75);
    else
        rr = 1:size(it.I, 1);
        cc = 1:size(it.I, 2);
    end

    ax = nexttile(tl);
    imagesc(ax, it.I(rr, cc)); axis(ax, 'off'); colormap(ax, gray(256)); clim(ax, [0 1]);
    title(ax, sprintf('%s (GT=%d px)', ids(r), nnz(it.gt)), 'Interpreter', 'none');

    ax = nexttile(tl);
    image(ax, makeOverlay(it.I(rr, cc), fmC8(rr, cc), it.gt(rr, cc))); axis(ax, 'off');
    if it.isDefective
        title(ax, sprintf('ConfC8: TP=%d FP=%d IoU=%.2f', pmC8.TP, pmC8.FP, pmC8.iou));
    else
        title(ax, sprintf('ConfC8: Normal FP=%d px (Alarm=%d)', pmC8.FP, pmC8.FP > 0));
    end

    ax = nexttile(tl);
    image(ax, makeOverlay(it.I(rr, cc), fmP1(rr, cc), it.gt(rr, cc))); axis(ax, 'off');
    if it.isDefective
        title(ax, sprintf('P1 Min20: TP=%d FP=%d IoU=%.2f', pmP1.TP, pmP1.FP, pmP1.iou));
    else
        title(ax, sprintf('P1 Min20: Normal FP=%d px (Alarm=%d)', pmP1.FP, pmP1.FP > 0));
    end
end
exportgraphics(fig, outPath, 'Resolution', 130);
end

function plotGLCMComparison(evalCache, ref32, ref16, cfg, glcmCfg, ppP1, outPath)
ids = ["0016_006_02", "0033_019_02"];
sp32 = struct('name', "orig_w32", 'mode', "orig_w32", 'fixedThreshold', 3.0);
sp16 = struct('name', "small_w16", 'mode', "small_w16", 'fixedThreshold', []);
fig = figure('Visible', 'off', 'Color', 'white', 'Position', [40 40 1400 620]);
cleanup = onCleanup(@() close(fig));
tl = tiledlayout(fig, numel(ids), 3, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, 'E05 Limited GLCM Refinement: Step 1 Clean-ROI W32 (z>3) vs. Refined W16 (Normal-Max Calibrated)', 'FontWeight', 'bold');

for r = 1:numel(ids)
    it = getItem(evalCache, ids(r));
    fk = char("f_" + it.fabricType);
    [~, ~, ~, fm32] = runGLCMStep4('detect', sp32, it, ref32.(fk), cfg, glcmCfg, ppP1);
    [~, ~, ~, fm16] = runGLCMStep4('detect', sp16, it, ref16.(fk), cfg, glcmCfg, ppP1);
    pm32 = evaluateMetrics(fm32, it.gt);
    pm16 = evaluateMetrics(fm16, it.gt);

    [yy, xx] = find(it.gt);
    rr = max(1, round(median(yy)) - 80):min(size(it.I, 1), round(median(yy)) + 80);
    cc = max(1, round(median(xx)) - 150):min(size(it.I, 2), round(median(xx)) + 150);

    ax = nexttile(tl);
    imagesc(ax, it.I(rr, cc)); axis(ax, 'image', 'off'); colormap(ax, gray(256)); clim(ax, [0 1]);
    title(ax, sprintf('%s Original (GT=%d px)', ids(r), nnz(it.gt)), 'Interpreter', 'none');

    ax = nexttile(tl);
    image(ax, makeOverlay(it.I(rr, cc), fm32(rr, cc), it.gt(rr, cc))); axis(ax, 'image', 'off');
    title(ax, sprintf('GLCM W32 Fixed z>3\nTP=%d FP=%d IoU=%.3f', pm32.TP, pm32.FP, pm32.iou));

    ax = nexttile(tl);
    image(ax, makeOverlay(it.I(rr, cc), fm16(rr, cc), it.gt(rr, cc))); axis(ax, 'image', 'off');
    title(ax, sprintf('GLCM W16 RobustMax\nTP=%d FP=%d IoU=%.3f', pm16.TP, pm16.FP, pm16.iou));
end
exportgraphics(fig, outPath, 'Resolution', 130);
end

function plotFinalTradeoffsAndRobustness(summaryTbl, robTbl, outPath)
fig = figure('Visible', 'off', 'Color', 'white', 'Position', [40 40 1450 600]);
cleanup = onCleanup(@() close(fig));
tl = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, 'Step 4 Final Candidate Comparison & 5-Seed Development Stability (Seeds 7, 19, 42, 71, 101)', 'FontWeight', 'bold');

ax1 = nexttile(tl);
sub = summaryTbl(summaryTbl.experiment_group == "E00" | summaryTbl.experiment_group == "E06", :);
scatter(ax1, sub.normal_alarms, sub.macro_iou, 85, sub.micro_f1, 'filled');
grid(ax1, 'on'); colormap(ax1, parula(256)); cb = colorbar(ax1); cb.Label.String = 'Micro F1';
xlabel(ax1, 'Normal-Image False Alarms (/28, Seed 42)');
ylabel(ax1, 'Macro IoU (63 Defective Images)');
title(ax1, 'Primary Seed-42 Trade-off (E00 vs. E06 Finalists)');
xline(ax1, 3.5, '--r', 'Preferred <= 3/28', 'LabelVerticalAlignment', 'bottom');
for k = 1:height(sub)
    text(ax1, sub.normal_alarms(k) + 0.08, sub.macro_iou(k) + 0.002, ...
        char(sub.config(k)), 'FontSize', 7.5, 'Interpreter', 'none');
end

ax2 = nexttile(tl);
cfgs = unique(robTbl.config, 'stable');
nC = numel(cfgs);
meansMIoU = zeros(nC, 1); stdsMIoU = zeros(nC, 1);
meansNA = zeros(nC, 1); stdsNA = zeros(nC, 1);
for k = 1:nC
    s = robTbl(robTbl.config == cfgs(k), :);
    meansMIoU(k) = mean(s.macro_iou);
    stdsMIoU(k) = std(s.macro_iou);
    meansNA(k) = mean(s.normal_alarms);
    stdsNA(k) = std(s.normal_alarms);
end
errorbar(ax2, meansNA, meansMIoU, stdsMIoU, stdsMIoU, stdsNA, stdsNA, 'o', ...
    'LineWidth', 1.5, 'MarkerSize', 7, 'MarkerFaceColor', [0.15 0.45 0.80]);
grid(ax2, 'on');
xlabel(ax2, 'Normal Alarms (/28, Mean +- SD across 5 Dev Seeds)');
ylabel(ax2, 'Macro IoU (Mean +- SD across 5 Dev Seeds)');
title(ax2, 'E07 Multi-Seed Stability (Disjoint Dev Partitions)');
for k = 1:nC
    text(ax2, meansNA(k) + 0.12, meansMIoU(k) + 0.003, char(cfgs(k)), ...
        'FontSize', 7.5, 'Interpreter', 'none');
end
exportgraphics(fig, outPath, 'Resolution', 130);
end

function rgb = makeOverlay(Igray, pred, gt)
base = min(max(double(Igray), 0), 1);
r = base; g = base; b = base;
tp = pred & gt; fp = pred & ~gt; fn = ~pred & gt;
r(tp) = 0.25 * r(tp); g(tp) = 0.45 * g(tp) + 0.55; b(tp) = 0.25 * b(tp);
r(fp) = 0.45 * r(fp) + 0.55; g(fp) = 0.20 * g(fp); b(fp) = 0.20 * b(fp);
r(fn) = 0.20 * r(fn); g(fn) = 0.35 * g(fn); b(fn) = 0.45 * b(fn) + 0.55;
rgb = cat(3, r, g, b);
end

function rgb = makeROIGTOverlay(Igray, roi, gt)
base = min(max(double(Igray), 0), 1);
r = base; g = base; b = base;
exc = ~roi;
r(exc) = 0.55 * r(exc); g(exc) = 0.55 * g(exc); b(exc) = 0.55 * b(exc);
lostGT = gt & ~roi;
keptGT = gt & roi;
r(keptGT) = 0.2; g(keptGT) = 0.45 * g(keptGT) + 0.55; b(keptGT) = 0.2;
r(lostGT) = 0.45 * r(lostGT) + 0.55; g(lostGT) = 0.15; b(lostGT) = 0.15;
rgb = cat(3, r, g, b);
end
