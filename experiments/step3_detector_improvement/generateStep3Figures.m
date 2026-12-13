function figPaths = generateStep3Figures(evalCache, fourierModels, refs, specs, summaryTbl, s3Cfg, figuresDir, cfg, revCfg, gaborOrigRef, gaborRevRef, bestBalancedInfo, bestHighSensInfo)
%GENERATESTEP3FIGURES Save diagnostic PNG figures for Step 3 experiments.
% Covers Fourier spectra/masks/residuals, fine vs coarse DoG, small-defect
% recovery, normal noise suppression, directional filters, regional texture
% disruption, 0016_006_02 halo, 0102_010_03 large-defect analysis, Gabor
% normalization comparison, raw vs final masks, normal false alarms, and
% overall metric comparisons (including explicit failure cases).

if ~isfolder(figuresDir)
    mkdir(figuresDir);
end
figPaths = strings(0, 1);

% 1. Fourier normal spectra & learned conjugate-symmetric notch masks.
p1 = fullfile(figuresDir, 'fig01_fourier_spectra_and_masks.png');
plotFourierSpectraAndMasks(fourierModels, s3Cfg.fourier, p1);
figPaths(end + 1, 1) = string(p1);

% 2. Fourier weave decomposition & residual examples (0016_006_02 & 0030_019_02).
p2 = fullfile(figuresDir, 'fig02_fourier_residual_examples.png');
plotFourierResidualExamples(evalCache, refs.F2_Fourier_ResSmooth1, specs.F2_Fourier_ResSmooth1, s3Cfg, p2);
figPaths(end + 1, 1) = string(p2);

% 3. Fine vs. original vs. coarse DoG on 0016_006_02 (halo) & 0094_027_05 (faint).
p3 = fullfile(figuresDir, 'fig03_dog_scales_comparison.png');
plotDoGScalesComparison(evalCache, refs, specs, s3Cfg, p3);
figPaths(end + 1, 1) = string(p3);

% 4. Detailed 0016_006_02 halo comparison (raw & final across DoG/Fourier/Best).
p4 = fullfile(figuresDir, 'fig04_halo_0016_006_02.png');
plotHaloComparison(evalCache, refs, specs, bestBalancedInfo, s3Cfg, p4);
figPaths(end + 1, 1) = string(p4);

% 5. Large-defect 0102_010_03 & failure case 0075_010_03 (regional texture disruption).
p5 = fullfile(figuresDir, 'fig05_large_defect_0102_and_0075.png');
plotLargeDefectComparison(evalCache, refs, specs, s3Cfg, p5);
figPaths(end + 1, 1) = string(p5);

% 6. Directional horizontal & vertical elongated DoG responses.
p6 = fullfile(figuresDir, 'fig06_directional_responses.png');
plotDirectionalComparison(evalCache, refs, specs, s3Cfg, p6);
figPaths(end + 1, 1) = string(p6);

% 7. Small-defect recovery & normal texture noise suppression.
p7 = fullfile(figuresDir, 'fig07_small_defects_and_normal_noise.png');
plotSmallAndNormalComparison(evalCache, refs.DoG_2_8_Orig, specs.DoG_2_8_Orig, bestBalancedInfo, bestHighSensInfo, s3Cfg, p7);
figPaths(end + 1, 1) = string(p7);

% 8. Original vs. P04-R Revised vs. Contrast-Normalized Gabor on Fabric 02.
p8 = fullfile(figuresDir, 'fig08_gabor_comparison_fabric02.png');
plotGaborComparison(evalCache, refs, specs, s3Cfg, cfg, revCfg, gaborOrigRef, gaborRevRef, p8);
figPaths(end + 1, 1) = string(p8);

% 9. Raw vs. final predictions for strongest balanced Step 3 candidate (success & fail).
p9 = fullfile(figuresDir, 'fig09_raw_vs_final_shortlist.png');
plotRawVsFinalShortlist(evalCache, bestBalancedInfo, s3Cfg, p9);
figPaths(end + 1, 1) = string(p9);

% 10. Normal-image false alarms comparison (D_P1 vs. strongest Step 3 candidates).
p10 = fullfile(figuresDir, 'fig10_normal_false_alarms.png');
plotNormalFalseAlarms(evalCache, refs.DoG_2_8_Orig, specs.DoG_2_8_Orig, bestBalancedInfo, bestHighSensInfo, s3Cfg, p10);
figPaths(end + 1, 1) = string(p10);

% 11. Step 3 experiment family summary chart.
p11 = fullfile(figuresDir, 'fig11_step3_summary_tradeoffs.png');
plotSummaryTradeoffs(summaryTbl, p11);
figPaths(end + 1, 1) = string(p11);
end

function item = findById(evalCache, targetId)
idx = find([evalCache.image_id] == string(targetId), 1);
assert(~isempty(idx), 'generateStep3Figures:MissingId', 'Image %s not in evalCache.', targetId);
item = evalCache(idx);
end

function [rRange, cRange] = cropWindowAroundGT(gt, roi, halfW, halfH)
[H, W] = size(gt);
if any(gt(:))
    [yy, xx] = find(gt);
    cy = round(median(yy));
    cx = round(median(xx));
else
    cols = find(any(roi, 1));
    cy = round(H / 2);
    cx = round(median(cols));
end
r1 = max(1, cy - halfH);
r2 = min(H, cy + halfH);
c1 = max(1, cx - halfW);
c2 = min(W, cx + halfW);
rRange = r1:r2;
cRange = c1:c2;
end

function plotFourierSpectraAndMasks(fourierModels, fCfg, outPath)
fabs = ["00", "02", "03", "06"];
fig = figure('Visible', 'off', 'Color', 'white', 'Position', [40 40 1400 820]);
cleanup = onCleanup(@() close(fig));
tl = tiledlayout(fig, 3, numel(fabs), 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, 'Normal Fabric 2D FFT Power Spectra, Learned Notch Masks, and Filtered Spectra (Dev Calibration Normals)', 'FontWeight', 'bold');

for k = 1:numel(fabs)
    fab = fabs(k);
    m = fourierModels.(char("f_" + fab));
    H = fourierWeaveModel('mask', m.tileSizePx, m.tileSizePx, m, fCfg);
    specBefore = log10(1 + m.avgPSD);
    specAfter = log10(1 + m.avgPSD .* (H.^2));
    cLim = [0, max(specBefore(:))];

    ax1 = nexttile(tl, k);
    imagesc(ax1, m.fxVec, m.fyVec, specBefore);
    axis(ax1, 'image'); colormap(ax1, parula(256)); clim(ax1, cLim);
    hold(ax1, 'on');
    plot(ax1, m.peaksFx, m.peaksFy, 'ro', 'MarkerSize', 6, 'LineWidth', 1.2);
    plot(ax1, -m.peaksFx, -m.peaksFy, 'ro', 'MarkerSize', 6, 'LineWidth', 1.2);
    hold(ax1, 'off');
    title(ax1, sprintf('Fabric %s: Normal log10(PSD)\nTop weave %.1f px', fab, m.dominantWavelengthPx(1)));
    xlabel(ax1, 'f_x (cyc/px)'); ylabel(ax1, 'f_y (cyc/px)');

    ax2 = nexttile(tl, numel(fabs) + k);
    imagesc(ax2, m.fxVec, m.fyVec, H);
    axis(ax2, 'image'); colormap(ax2, gray(256)); clim(ax2, [0 1]);
    title(ax2, sprintf('Fabric %s: Notch Mask H(f)\nSuppressed %.1f%% HF energy', fab, 100 * m.suppressedEnergyFrac));
    xlabel(ax2, 'f_x (cyc/px)'); ylabel(ax2, 'f_y (cyc/px)');

    ax3 = nexttile(tl, 2 * numel(fabs) + k);
    imagesc(ax3, m.fxVec, m.fyVec, specAfter);
    axis(ax3, 'image'); colormap(ax3, parula(256)); clim(ax3, cLim);
    title(ax3, sprintf('Fabric %s: Filtered log10(PSD)', fab));
    xlabel(ax3, 'f_x (cyc/px)'); ylabel(ax3, 'f_y (cyc/px)');
end
exportgraphics(fig, outPath, 'Resolution', 130);
end

function plotFourierResidualExamples(evalCache, refF2, specF2, s3Cfg, outPath)
ids = ["0016_006_02", "0030_019_02"];
fig = figure('Visible', 'off', 'Color', 'white', 'Position', [40 40 1500 620]);
cleanup = onCleanup(@() close(fig));
tl = tiledlayout(fig, numel(ids), 5, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, 'Fourier Weave Decomposition and Smoothed Residual (F2, sigma=1) on Zoomed Crops', 'FontWeight', 'bold');

for k = 1:numel(ids)
    item = findById(evalCache, ids(k));
    fabKey = char("f_" + item.fabricType);
    fRef = refF2.(fabKey);
    [sc, effROI] = computeStep3Score(specF2, item.I, item.roi, fRef, s3Cfg, item.fourier);
    [rr, cc] = cropWindowAroundGT(item.gt, effROI, 110, 75);
    normSc = sc / max(fRef.threshold, 1e-12);

    ax = nexttile(tl); imagesc(ax, item.I(rr, cc)); axis(ax, 'image', 'off'); colormap(ax, gray(256)); clim(ax, [0 1]);
    title(ax, sprintf('%s Original', ids(k)), 'Interpreter', 'none');

    ax = nexttile(tl); imagesc(ax, item.fourier.periodic(rr, cc)); axis(ax, 'image', 'off'); colormap(ax, gray(256)); clim(ax, [-0.25 0.25]);
    title(ax, 'Extracted Periodic Weave');

    ax = nexttile(tl); imagesc(ax, item.fourier.residual(rr, cc)); axis(ax, 'image', 'off'); colormap(ax, gray(256)); clim(ax, [-0.25 0.25]);
    title(ax, 'Fourier Residual R(x,y)');

    ax = nexttile(tl); imagesc(ax, normSc(rr, cc)); axis(ax, 'image', 'off'); colormap(ax, parula(256)); clim(ax, [0 2.5]); colorbar(ax);
    title(ax, 'Normalized Score S/T (F2)');

    ax = nexttile(tl); imagesc(ax, item.gt(rr, cc)); axis(ax, 'image', 'off'); colormap(ax, gray(256)); clim(ax, [0 1]);
    title(ax, sprintf('Canonical GT (%d px)', nnz(item.gt)));
end
exportgraphics(fig, outPath, 'Resolution', 130);
end

function plotDoGScalesComparison(evalCache, refs, specs, s3Cfg, outPath)
ids = ["0016_006_02", "0094_027_05"];
scaleKeys = ["DoG_1_3", "DoG_2_8_Orig", "DoG_4_12"];
scaleTitles = ["Fine DoG [1, 3] (S/T)", "Orig DoG [2, 8] (S/T)", "Coarse DoG [4, 12] (S/T)"];
fig = figure('Visible', 'off', 'Color', 'white', 'Position', [40 40 1500 620]);
cleanup = onCleanup(@() close(fig));
tl = tiledlayout(fig, numel(ids), 5, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, 'Fine vs. Original vs. Coarse DoG Normalized Anomaly Maps (S / T_fabric, Common Scale [0, 2.5])', 'FontWeight', 'bold');

for r = 1:numel(ids)
    item = findById(evalCache, ids(r));
    fabKey = char("f_" + item.fabricType);
    [rr, cc] = cropWindowAroundGT(item.gt, item.roi, 120, 80);

    ax = nexttile(tl); imagesc(ax, item.I(rr, cc)); axis(ax, 'image', 'off'); colormap(ax, gray(256)); clim(ax, [0 1]);
    title(ax, sprintf('%s Original', ids(r)), 'Interpreter', 'none');

    for s = 1:numel(scaleKeys)
        sk = char(scaleKeys(s));
        fRef = refs.(sk).(fabKey);
        [sc, ~] = computeStep3Score(specs.(sk), item.I, item.roi, fRef, s3Cfg, item.fourier);
        ax = nexttile(tl); imagesc(ax, sc(rr, cc) / max(fRef.threshold, 1e-12));
        axis(ax, 'image', 'off'); colormap(ax, parula(256)); clim(ax, [0 2.5]); colorbar(ax);
        title(ax, scaleTitles(s));
    end

    ax = nexttile(tl); imagesc(ax, item.gt(rr, cc)); axis(ax, 'image', 'off'); colormap(ax, gray(256)); clim(ax, [0 1]);
    title(ax, sprintf('GT (%d px)', nnz(item.gt)));
end
exportgraphics(fig, outPath, 'Resolution', 130);
end

function plotHaloComparison(evalCache, refs, specs, bestBalancedInfo, s3Cfg, outPath)
item = findById(evalCache, "0016_006_02");
fabKey = char("f_" + item.fabricType);
[rr, cc] = cropWindowAroundGT(item.gt, item.roi, 140, 90);
ppFixed = s3Cfg.fixedPostprocessing;

candidates = { ...
    struct('title', "Ref D_P1 (DoG [2,8])", 'spec', specs.DoG_2_8_Orig, 'ref', refs.DoG_2_8_Orig.(fabKey), 'pp', ppFixed), ...
    struct('title', "Fine DoG [1,3]", 'spec', specs.DoG_1_3, 'ref', refs.DoG_1_3.(fabKey), 'pp', ppFixed), ...
    struct('title', "F2 Fourier Smooth1", 'spec', specs.F2_Fourier_ResSmooth1, 'ref', refs.F2_Fourier_ResSmooth1.(fabKey), 'pp', ppFixed), ...
    struct('title', "Best Step 3: " + bestBalancedInfo.shortName, 'spec', bestBalancedInfo.spec, 'ref', bestBalancedInfo.ref.(fabKey), 'pp', bestBalancedInfo.ppCfg)};

fig = figure('Visible', 'off', 'Color', 'white', 'Position', [40 40 1500 720]);
cleanup = onCleanup(@() close(fig));
tl = tiledlayout(fig, 2, 4, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, '0016_006_02 Halo Analysis (GT = 2,375 px): Normalized Score (Top) vs. Final Prediction Overlay (Bottom)', 'FontWeight', 'bold');

for k = 1:numel(candidates)
    c = candidates{k};
    [sc, effROI] = computeStep3Score(c.spec, item.I, item.roi, c.ref, s3Cfg, item.fourier);
    [pred, ~] = postprocessStep2(sc, c.ref.threshold, effROI, c.pp);
    pm = evaluateMetrics(pred, item.gt);

    ax1 = nexttile(tl, k);
    imagesc(ax1, sc(rr, cc) / max(c.ref.threshold, 1e-12));
    axis(ax1, 'image', 'off'); colormap(ax1, parula(256)); clim(ax1, [0 3.0]); colorbar(ax1);
    title(ax1, sprintf('%s\nS/T Heatmap', c.title), 'Interpreter', 'none');

    ax2 = nexttile(tl, 4 + k);
    ov = makeTPFPFNOverlay(item.I(rr, cc), pred(rr, cc), item.gt(rr, cc));
    image(ax2, ov); axis(ax2, 'image', 'off');
    title(ax2, sprintf('TP=%d FP=%d IoU=%.3f', pm.TP, pm.FP, pm.iou));
end
exportgraphics(fig, outPath, 'Resolution', 130);
end

function plotLargeDefectComparison(evalCache, refs, specs, s3Cfg, outPath)
ids = ["0102_010_03", "0075_010_03"];
ppFixed = s3Cfg.fixedPostprocessing;
fig = figure('Visible', 'off', 'Color', 'white', 'Position', [40 40 1550 680]);
cleanup = onCleanup(@() close(fig));
tl = tiledlayout(fig, numel(ids), 4, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, 'Large 010 Broken-Pick Analysis: 0102_010_03 (Success on Periodic Energy) vs. 0075_010_03 (Failure Case)', 'FontWeight', 'bold');

for r = 1:numel(ids)
    item = findById(evalCache, ids(r));
    fabKey = char("f_" + item.fabricType);

    refD = refs.DoG_2_8_Orig.(fabKey);
    [scD, roiD] = computeStep3Score(specs.DoG_2_8_Orig, item.I, item.roi, refD, s3Cfg, item.fourier);
    [predD, ~] = postprocessStep2(scD, refD.threshold, roiD, ppFixed);
    pmD = evaluateMetrics(predD, item.gt);

    refR = refs.Reg_PeriodicEnergy_ImgNorm_W32.(fabKey);
    [scR, roiR] = computeStep3Score(specs.Reg_PeriodicEnergy_ImgNorm_W32, item.I, item.roi, refR, s3Cfg, item.fourier);
    [predR, ~] = postprocessStep2(scR, refR.threshold, roiR, ppFixed);
    pmR = evaluateMetrics(predR, item.gt);

    % Show a wide horizontal strip covering the GT columns.
    [~, xx] = find(item.gt);
    c1 = max(1, min(xx) - 100);
    c2 = min(size(item.I, 2), max(xx) + 100);
    cc = c1:c2;

    ax = nexttile(tl); imagesc(ax, item.I(:, cc)); axis(ax, 'off'); colormap(ax, gray(256)); clim(ax, [0 1]);
    title(ax, sprintf('%s Original (GT=%d px)', ids(r), nnz(item.gt)), 'Interpreter', 'none');

    ax = nexttile(tl); image(ax, makeTPFPFNOverlay(item.I(:, cc), predD(:, cc), item.gt(:, cc))); axis(ax, 'off');
    title(ax, sprintf('Ref D_P1 (DoG [2,8])\nTP=%d FP=%d IoU=%.3f', pmD.TP, pmD.FP, pmD.iou));

    ax = nexttile(tl); imagesc(ax, scR(:, cc) / max(refR.threshold, 1e-12)); axis(ax, 'off');
    colormap(ax, parula(256)); clim(ax, [0 2.0]); colorbar(ax);
    title(ax, sprintf('Reg Periodic Energy (W32 ImgNorm)\nS/T Heatmap'));

    ax = nexttile(tl); image(ax, makeTPFPFNOverlay(item.I(:, cc), predR(:, cc), item.gt(:, cc))); axis(ax, 'off');
    title(ax, sprintf('Reg Periodic Energy Pred\nTP=%d FP=%d IoU=%.3f', pmR.TP, pmR.FP, pmR.iou));
end
exportgraphics(fig, outPath, 'Resolution', 130);
end

function plotDirectionalComparison(evalCache, refs, specs, s3Cfg, outPath)
ids = ["0005_002_01", "0002_002_00"];
fig = figure('Visible', 'off', 'Color', 'white', 'Position', [40 40 1500 600]);
cleanup = onCleanup(@() close(fig));
tl = tiledlayout(fig, numel(ids), 5, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, 'Directional Elongated Gaussian DoG Responses (Horizontal, Vertical, Fused H+V; Common Scale S/T [0, 2.5])', 'FontWeight', 'bold');

for r = 1:numel(ids)
    item = findById(evalCache, ids(r));
    fabKey = char("f_" + item.fabricType);
    [rr, cc] = cropWindowAroundGT(item.gt, item.roi, 120, 80);

    ax = nexttile(tl); imagesc(ax, item.I(rr, cc)); axis(ax, 'image', 'off'); colormap(ax, gray(256)); clim(ax, [0 1]);
    title(ax, sprintf('%s Original', ids(r)), 'Interpreter', 'none');

    dKeys = ["Dir_Horiz_DoG", "Dir_Vert_DoG", "Dir_Fused_HV_DoG"];
    dLbls = ["Horizontal DoG (S/T)", "Vertical DoG (S/T)", "Fused H+V (S/T)"];
    for d = 1:3
        dk = char(dKeys(d));
        fRef = refs.(dk).(fabKey);
        [sc, ~] = computeStep3Score(specs.(dk), item.I, item.roi, fRef, s3Cfg, item.fourier);
        ax = nexttile(tl); imagesc(ax, sc(rr, cc) / max(fRef.threshold, 1e-12));
        axis(ax, 'image', 'off'); colormap(ax, parula(256)); clim(ax, [0 2.5]); colorbar(ax);
        title(ax, dLbls(d));
    end

    ax = nexttile(tl); imagesc(ax, item.gt(rr, cc)); axis(ax, 'image', 'off'); colormap(ax, gray(256)); clim(ax, [0 1]);
    title(ax, sprintf('GT (%d px)', nnz(item.gt)));
end
exportgraphics(fig, outPath, 'Resolution', 130);
end

function plotSmallAndNormalComparison(evalCache, refDP1, specDP1, bestBal, bestHS, s3Cfg, outPath)
ids = ["0030_019_02", "0032_019_02", "0002_000_02"];
ppFixed = s3Cfg.fixedPostprocessing;
fig = figure('Visible', 'off', 'Color', 'white', 'Position', [40 40 1500 780]);
cleanup = onCleanup(@() close(fig));
tl = tiledlayout(fig, numel(ids), 4, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, 'Small-Defect Recovery (0030, 0032) & Normal Texture Noise Suppression (0002_000_02): TP=Green, FP=Red, FN=Blue', 'FontWeight', 'bold');

for r = 1:numel(ids)
    item = findById(evalCache, ids(r));
    fabKey = char("f_" + item.fabricType);
    [rr, cc] = cropWindowAroundGT(item.gt, item.roi, 70, 50);

    ax = nexttile(tl); imagesc(ax, item.I(rr, cc)); axis(ax, 'image', 'off'); colormap(ax, gray(256)); clim(ax, [0 1]);
    title(ax, sprintf('%s (GT=%d px)', ids(r), nnz(item.gt)), 'Interpreter', 'none');

    triplets = { ...
        struct('name', "Ref D_P1", 'spec', specDP1, 'ref', refDP1.(fabKey), 'pp', ppFixed), ...
        struct('name', bestBal.shortName, 'spec', bestBal.spec, 'ref', bestBal.ref.(fabKey), 'pp', bestBal.ppCfg), ...
        struct('name', bestHS.shortName, 'spec', bestHS.spec, 'ref', bestHS.ref.(fabKey), 'pp', bestHS.ppCfg)};

    for k = 1:3
        t = triplets{k};
        [sc, effROI] = computeStep3Score(t.spec, item.I, item.roi, t.ref, s3Cfg, item.fourier);
        [pred, ~] = postprocessStep2(sc, t.ref.threshold, effROI, t.pp);
        pm = evaluateMetrics(pred, item.gt);
        ax = nexttile(tl); image(ax, makeTPFPFNOverlay(item.I(rr, cc), pred(rr, cc), item.gt(rr, cc)));
        axis(ax, 'image', 'off');
        if item.isDefective
            title(ax, sprintf('%s\nTP=%d FP=%d IoU=%.2f', t.name, pm.TP, pm.FP, pm.iou), 'Interpreter', 'none');
        else
            title(ax, sprintf('%s\nNormal FP=%d px', t.name, pm.FP), 'Interpreter', 'none');
        end
    end
end
exportgraphics(fig, outPath, 'Resolution', 130);
end

function plotGaborComparison(evalCache, refs, specs, s3Cfg, cfg, revCfg, gaborOrigRef, gaborRevRef, outPath)
ids = ["0010_006_02", "0068_023_02"];
ppFixed = s3Cfg.fixedPostprocessing;
fig = figure('Visible', 'off', 'Color', 'white', 'Position', [40 40 1550 660]);
cleanup = onCleanup(@() close(fig));
tl = tiledlayout(fig, numel(ids), 4, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, 'Fabric 02 Gabor Comparison: Original vs. P04-R Revised vs. Global & Local Contrast Normalization (TP=Green, FP=Red, FN=Blue)', 'FontWeight', 'bold');

for r = 1:numel(ids)
    item = findById(evalCache, ids(r));
    fabKey = char("f_" + item.fabricType);
    cols = find(any(item.roi, 1));
    cc = cols(1):min(cols(end), cols(1) + 1200);

    % 1. Original Gabor
    refO = gaborOrigRef([gaborOrigRef.fabricType] == item.fabricType);
    gRef = struct('fabricType', refO.fabricType, 'gabor', refO.model);
    [rawO, ~] = detectGabor(item.I, cfg, gRef);
    predO = postprocessMask(rawO, cfg);
    pmO = evaluateMetrics(predO, item.gt);

    % 2. P04-R Revised Gabor
    refR = gaborRevRef([gaborRevRef.fabricType] == item.fabricType);
    Irev = preprocessImage(item.raw, revCfg);
    roiR = detectFabricROI(Irev, revCfg);
    [rawR, ~] = detectGabor(Irev, revCfg, refR);
    predR = postprocessMask(rawR, revCfg) & roiR;
    pmR = evaluateMetrics(predR, item.gt);

    % 3. Global Contrast-Normalized Gabor
    refG5 = refs.G5_Gabor_GlobalContrastNorm.(fabKey);
    [scG5, roiG5] = computeStep3Score(specs.G5_Gabor_GlobalContrastNorm, item.I, item.roi, refG5, s3Cfg, item.fourier);
    [predG5, ~] = postprocessStep2(scG5, refG5.threshold, roiG5, ppFixed);
    pmG5 = evaluateMetrics(predG5, item.gt);

    % 4. Local Contrast-Normalized Gabor
    refG6 = refs.G6_Gabor_LocalContrastNorm.(fabKey);
    [scG6, roiG6] = computeStep3Score(specs.G6_Gabor_LocalContrastNorm, item.I, item.roi, refG6, s3Cfg, item.fourier);
    [predG6, ~] = postprocessStep2(scG6, refG6.threshold, roiG6, ppFixed);
    pmG6 = evaluateMetrics(predG6, item.gt);

    preds = {predO, predR, predG5, predG6};
    pms = {pmO, pmR, pmG5, pmG6};
    names = ["G1 Original Gabor", "G2 P04-R Revised", "G5 Global ContrastNorm", "G6 Local ContrastNorm"];
    for k = 1:4
        ax = nexttile(tl);
        image(ax, makeTPFPFNOverlay(item.I(:, cc), preds{k}(:, cc), item.gt(:, cc)));
        axis(ax, 'off');
        title(ax, sprintf('%s | %s\nTP=%d FP=%d IoU=%.3f', ids(r), names(k), pms{k}.TP, pms{k}.FP, pms{k}.iou), 'Interpreter', 'none');
    end
end
exportgraphics(fig, outPath, 'Resolution', 130);
end

function plotRawVsFinalShortlist(evalCache, bestBal, s3Cfg, outPath)
ids = ["0033_019_02", "0016_006_02", "0094_027_05"];
fig = figure('Visible', 'off', 'Color', 'white', 'Position', [40 40 1450 760]);
cleanup = onCleanup(@() close(fig));
tl = tiledlayout(fig, numel(ids), 4, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, sprintf('Raw vs. Final Predictions (%s): Representative Successes & Difficult Case', bestBal.shortName), 'FontWeight', 'bold', 'Interpreter', 'none');

for r = 1:numel(ids)
    item = findById(evalCache, ids(r));
    fabKey = char("f_" + item.fabricType);
    fRef = bestBal.ref.(fabKey);
    [sc, effROI] = computeStep3Score(bestBal.spec, item.I, item.roi, fRef, s3Cfg, item.fourier);
    [finalMask, ppDiag] = postprocessStep2(sc, fRef.threshold, effROI, bestBal.ppCfg);
    [rr, cc] = cropWindowAroundGT(item.gt, effROI, 110, 75);
    pmRaw = evaluateMetrics(ppDiag.baseRawMask, item.gt);
    pmFin = evaluateMetrics(finalMask, item.gt);

    ax = nexttile(tl); imagesc(ax, item.I(rr, cc)); axis(ax, 'image', 'off'); colormap(ax, gray(256)); clim(ax, [0 1]);
    title(ax, sprintf('%s Original', ids(r)), 'Interpreter', 'none');

    ax = nexttile(tl); imagesc(ax, sc(rr, cc) / max(fRef.threshold, 1e-12)); axis(ax, 'image', 'off');
    colormap(ax, parula(256)); clim(ax, [0 2.5]); colorbar(ax);
    title(ax, 'Normalized Score (S/T)');

    ax = nexttile(tl); image(ax, makeTPFPFNOverlay(item.I(rr, cc), ppDiag.baseRawMask(rr, cc), item.gt(rr, cc)));
    axis(ax, 'image', 'off');
    title(ax, sprintf('Raw (S>T): TP=%d FP=%d', pmRaw.TP, pmRaw.FP));

    ax = nexttile(tl); image(ax, makeTPFPFNOverlay(item.I(rr, cc), finalMask(rr, cc), item.gt(rr, cc)));
    axis(ax, 'image', 'off');
    title(ax, sprintf('Final: TP=%d FP=%d IoU=%.3f', pmFin.TP, pmFin.FP, pmFin.iou));
end
exportgraphics(fig, outPath, 'Resolution', 130);
end

function plotNormalFalseAlarms(evalCache, refDP1, specDP1, bestBal, bestHS, s3Cfg, outPath)
ids = ["0006_000_05", "0013_000_05", "0009_000_06"];
ppFixed = s3Cfg.fixedPostprocessing;
fig = figure('Visible', 'off', 'Color', 'white', 'Position', [40 40 1500 720]);
cleanup = onCleanup(@() close(fig));
tl = tiledlayout(fig, numel(ids), 3, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, 'Normal-Image False-Alarm Inspection (Red = FP Pixels; Full ROI Width)', 'FontWeight', 'bold');

for r = 1:numel(ids)
    item = findById(evalCache, ids(r));
    fabKey = char("f_" + item.fabricType);
    triplets = { ...
        struct('name', "Ref D_P1", 'spec', specDP1, 'ref', refDP1.(fabKey), 'pp', ppFixed), ...
        struct('name', bestBal.shortName, 'spec', bestBal.spec, 'ref', bestBal.ref.(fabKey), 'pp', bestBal.ppCfg), ...
        struct('name', bestHS.shortName, 'spec', bestHS.spec, 'ref', bestHS.ref.(fabKey), 'pp', bestHS.ppCfg)};

    for k = 1:3
        t = triplets{k};
        [sc, effROI] = computeStep3Score(t.spec, item.I, item.roi, t.ref, s3Cfg, item.fourier);
        [pred, ~] = postprocessStep2(sc, t.ref.threshold, effROI, t.pp);
        ax = nexttile(tl);
        image(ax, makeTPFPFNOverlay(item.I, pred, item.gt));
        axis(ax, 'off');
        title(ax, sprintf('%s | %s\nFP=%d px (Alarm=%d)', ids(r), t.name, nnz(pred), any(pred(:))), 'Interpreter', 'none');
    end
end
exportgraphics(fig, outPath, 'Resolution', 130);
end

function plotSummaryTradeoffs(summaryTbl, outPath)
fig = figure('Visible', 'off', 'Color', 'white', 'Position', [40 40 1400 620]);
cleanup = onCleanup(@() close(fig));
tl = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tl, 'Step 3 Development Performance Trade-offs (Seed-42 Dev: 63 Defective, 28 Normal)', 'FontWeight', 'bold');

ax1 = nexttile(tl);
scatter(ax1, summaryTbl.normal_alarms, summaryTbl.iou_ge_010, 65, summaryTbl.macro_iou, 'filled');
grid(ax1, 'on'); colormap(ax1, parula(256)); cb = colorbar(ax1); cb.Label.String = 'Macro IoU';
xlabel(ax1, 'Normal-Image False Alarms (/28)');
ylabel(ax1, 'Defective Images with IoU >= 0.10 (/63)');
title(ax1, 'Localization (IoU >= 0.10) vs. Normal Alarms');
xline(ax1, 3.5, '--r', 'Preferred <= 3/28', 'LabelVerticalAlignment', 'bottom');
for k = 1:height(summaryTbl)
    if summaryTbl.iou_ge_010(k) >= 28 || summaryTbl.config(k) == "F2_Fourier_ResSmooth1" || ...
            startsWith(summaryTbl.config(k), "E08_") || startsWith(summaryTbl.config(k), "E09_")
        text(ax1, summaryTbl.normal_alarms(k) + 0.15, summaryTbl.iou_ge_010(k) + 0.3, ...
            char(summaryTbl.config(k)), 'FontSize', 7, 'Interpreter', 'none');
    end
end

ax2 = nexttile(tl);
scatter(ax2, summaryTbl.area_medae_px, summaryTbl.micro_f1, 65, summaryTbl.normal_alarms, 'filled');
grid(ax2, 'on'); colormap(ax2, turbo(256)); cb2 = colorbar(ax2); cb2.Label.String = 'Normal Alarms (/28)';
xlabel(ax2, 'Median Absolute Area Error (px, log scale)');
ylabel(ax2, 'Micro F1 (91 Dev Images)');
set(ax2, 'XScale', 'log');
title(ax2, 'Micro F1 vs. Median Area Error');
for k = 1:height(summaryTbl)
    if summaryTbl.micro_f1(k) >= 0.095 && summaryTbl.normal_alarms(k) <= 6
        text(ax2, summaryTbl.area_medae_px(k) * 1.03, summaryTbl.micro_f1(k), ...
            char(summaryTbl.config(k)), 'FontSize', 7, 'Interpreter', 'none');
    end
end
exportgraphics(fig, outPath, 'Resolution', 130);
end

function rgb = makeTPFPFNOverlay(Igray, pred, gt)
base = min(max(double(Igray), 0), 1);
r = base; g = base; b = base;
tp = pred & gt;
fp = pred & ~gt;
fn = ~pred & gt;
r(tp) = 0.25 * r(tp); g(tp) = 0.45 * g(tp) + 0.55; b(tp) = 0.25 * b(tp);
r(fp) = 0.45 * r(fp) + 0.55; g(fp) = 0.20 * g(fp); b(fp) = 0.20 * b(fp);
r(fn) = 0.20 * r(fn); g(fn) = 0.35 * g(fn); b(fn) = 0.45 * b(fn) + 0.55;
rgb = cat(3, r, g, b);
end
