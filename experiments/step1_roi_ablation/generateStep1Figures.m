function generatedFiles = generateStep1Figures( ...
    repoRoot, evaluation, cfg, roiCfg, refsByConfig, figDir)
%GENERATESTEP1FIGURES Save diagnostic Step 1 comparison figures to disk.
% Generates full-strip and zoomed-region diagnostic figures comparing
% Original (Config A) versus Edge-Connected ROI (Config B) and Combined
% (Config D) for representative watchlist, hard, normal, and small cases.

if ~isfolder(figDir)
    mkdir(figDir);
end

% Representative set covering successes, failures, hard cases, normals, and small defects.
caseIds = [ ...
    "0094_027_05"; ... % Near-edge knot, nonstandard width 3796, erased by ROI A
    "0102_010_03"; ... % Large texture-disruption broken pick (36.5% of dev GT)
    "0062_022_00"; ... % Cut selvage near left edge, erased by ROI A
    "0030_019_02"; ... % Very small (12 px) fuzzy ball, erased by ROI A
    "0091_030_01"; ... % Nep in left third, erased by ROI A
    "0005_002_01"; ... % Broken end + strong left-border FP in v2
    "0002_002_00"; ... % Broken end hidden by contaminated Fabric 00 threshold
    "0016_006_02"; ... % Bright broken yarn (area over-segmentation check)
    "0013_000_05"; ... % Fabric 05 normal false alarm case
    "0002_000_02"; ... % Fabric 02 normal GLCM border false alarm case
    "0031_019_02"  ... % Very small (10 px) fuzzy ball close-up
    ];

generatedFiles = strings(0, 1);

for idx = 1:numel(caseIds)
    id = caseIds(idx);
    rowIdx = find(evaluation.image_id == id, 1);
    if isempty(rowIdx)
        continue;
    end
    row = evaluation(rowIdx, :);
    raw = imread(fullfile(repoRoot, row.image_path));
    if row.is_defective == 1
        gt = logical(imread(fullfile(repoRoot, row.mask_path)));
    else
        gt = false(size(raw));
    end

    % Run Improved DoG under Config A (Original), Config B (New ROI), Config D (New ROI + Robust).
    refA = getFabricRef(refsByConfig.improved_A, row.fabric_type);
    refB = getFabricRef(refsByConfig.improved_B, row.fabric_type);
    refD = getFabricRef(refsByConfig.improved_D, row.fabric_type);

    resA = runDetectorStep1(raw, 'improved', 'original', cfg, roiCfg, refA);
    resB = runDetectorStep1(raw, 'improved', 'edge_connected', cfg, roiCfg, refB);
    resD = runDetectorStep1(raw, 'improved', 'edge_connected', cfg, roiCfg, refD);

    % Determine zoom window: around GT if defective, otherwise around left border.
    [~, W] = size(raw);
    if any(gt(:))
        [~, gtCols] = find(gt);
        cCenter = round(mean(gtCols));
        halfWin = max(140, round(0.6 * (max(gtCols) - min(gtCols) + 1)) + 80);
        if nnz(gt) < 40
            halfWin = 120; % Tighter close-up for very small defects.
        end
        z1 = max(1, cCenter - halfWin);
        z2 = min(W, cCenter + halfWin);
    else
        z1 = 1;
        z2 = min(W, 700);
    end

    fig = figure('Visible', 'off', 'Position', [50, 50, 1400, 920], 'Color', 'w');

    % Panel 1: Full strip with ROI boundaries, excluded area tint, and GT.
    subplot(4, 2, [1, 2]);
    rgbFull = buildOverviewOverlay(im2double(raw), resA.effectiveROI, resB.effectiveROI, gt);
    imshow(rgbFull, 'InitialMagnification', 'fit');
    hold on;
    if resA.roiInfo.leftCut > 0
        xline(resA.roiInfo.leftCut + 0.5, 'r--', 'LineWidth', 1.4);
    end
    if resB.roiInfo.leftCut > 0
        xline(resB.roiInfo.leftCut + 0.5, 'c-', 'LineWidth', 1.6);
    end
    if resB.roiInfo.rightCut > 0
        xline(W - resB.roiInfo.rightCut + 0.5, 'c-', 'LineWidth', 1.6);
    end
    hold off;
    lostA = nnz(gt & ~resA.effectiveROI);
    lostB = nnz(gt & ~resB.effectiveROI);
    title(sprintf('%s (Fabric %s, GT=%d px) | Red--: v2 left=%d (lost=%d) | Cyan: New ROI [%d, R=%d] (lost=%d)', ...
        id, row.fabric_type, nnz(gt), resA.roiInfo.leftCut, lostA, ...
        resB.roiInfo.leftCut, resB.roiInfo.rightCut, lostB), ...
        'Interpreter', 'none', 'FontSize', 10);

    % Panel 2: Zoomed crop of original image + GT outline + lost GT highlight.
    subplot(4, 2, 3);
    rgbZoom = buildZoomGtOverlay(im2double(raw(:, z1:z2)), gt(:, z1:z2), resB.effectiveROI(:, z1:z2));
    imshow(rgbZoom, 'InitialMagnification', 'fit');
    title(sprintf('Zoom cols %d..%d | Green=GT retained, Magenta=GT lost by New ROI', z1, z2), ...
        'FontSize', 9);

    % Panel 3: Left-margin crop showing old vs new ROI cut on the actual edge.
    subplot(4, 2, 4);
    edgeMax = min(W, max([600, resA.roiInfo.leftCut + 120, resB.roiInfo.leftCut + 120]));
    rgbEdge = buildOverviewOverlay(im2double(raw(:, 1:edgeMax)), ...
        resA.effectiveROI(:, 1:edgeMax), resB.effectiveROI(:, 1:edgeMax), gt(:, 1:edgeMax));
    imshow(rgbEdge, 'InitialMagnification', 'fit');
    hold on;
    if resA.roiInfo.leftCut > 0
        xline(resA.roiInfo.leftCut + 0.5, 'r--', 'LineWidth', 1.5);
    end
    if resB.roiInfo.leftCut > 0
        xline(resB.roiInfo.leftCut + 0.5, 'c-', 'LineWidth', 1.6);
    end
    hold off;
    title(sprintf('Left margin cols 1..%d (Red-- v2=%d, Cyan New=%d)', ...
        edgeMax, resA.roiInfo.leftCut, resB.roiInfo.leftCut), 'FontSize', 9);

    % Panel 4: Original DoG score map (Config A, zoomed).
    subplot(4, 2, 5);
    sMax = max([0.12, refA.model.threshold * 1.2, max(resA.score(:, z1:z2), [], 'all')]);
    imshow(resA.score(:, z1:z2), [0, sMax], 'InitialMagnification', 'fit');
    colormap(gca, parula);
    title(sprintf('Config A Score (thr=%.4f, rawTP=%d, rawFP=%d)', ...
        refA.model.threshold, nnz(resA.rawMask & gt), nnz(resA.rawMask & ~gt)), 'FontSize', 9);

    % Panel 5: Experimental DoG score map (Config B/D, zoomed).
    subplot(4, 2, 6);
    sMaxB = max([0.10, refB.model.threshold * 1.5, max(resB.score(:, z1:z2), [], 'all')]);
    imshow(resB.score(:, z1:z2), [0, sMaxB], 'InitialMagnification', 'fit');
    colormap(gca, parula);
    title(sprintf('Config B/D Score (thrB=%.4f, thrD=%.4f, rawTP_B=%d)', ...
        refB.model.threshold, refD.model.threshold, nnz(resB.rawMask & gt)), 'FontSize', 9);

    % Panel 6: Config A prediction overlay (zoomed).
    subplot(4, 2, 7);
    imshow(buildPredOverlay(im2double(raw(:, z1:z2)), gt(:, z1:z2), ...
        resA.rawMask(:, z1:z2), resA.mask(:, z1:z2)), 'InitialMagnification', 'fit');
    mA = evaluateMetrics(resA.mask, gt);
    title(sprintf('Config A Pred | TP=%d FP=%d IoU=%.3f (Yellow=TP, Red=FP, Green=FN, Blue=raw-only)', ...
        mA.TP, mA.FP, zeroIfNan(mA.iou)), 'FontSize', 9);

    % Panel 7: Config B vs D prediction overlay (zoomed, showing Config B).
    subplot(4, 2, 8);
    imshow(buildPredOverlay(im2double(raw(:, z1:z2)), gt(:, z1:z2), ...
        resB.rawMask(:, z1:z2), resB.mask(:, z1:z2)), 'InitialMagnification', 'fit');
    mB = evaluateMetrics(resB.mask, gt);
    mD = evaluateMetrics(resD.mask, gt);
    title(sprintf('Config B Pred (TP=%d FP=%d IoU=%.3f) | Config D (TP=%d FP=%d IoU=%.3f)', ...
        mB.TP, mB.FP, zeroIfNan(mB.iou), mD.TP, mD.FP, zeroIfNan(mD.iou)), 'FontSize', 9);

    outPath = fullfile(figDir, sprintf('step1_diag_%s.png', id));
    exportgraphics(fig, outPath, 'Resolution', 150);
    close(fig);
    generatedFiles(end + 1, 1) = string(outPath); %#ok<AGROW>
end

% Additional GLCM before-vs-after clean ROI comparison figure on 0002_000_02 and 0016_006_02.
glcmCases = ["0002_000_02", "0016_006_02"];
for idx = 1:numel(glcmCases)
    id = glcmCases(idx);
    rowIdx = find(evaluation.image_id == id, 1);
    if isempty(rowIdx)
        continue;
    end
    row = evaluation(rowIdx, :);
    raw = imread(fullfile(repoRoot, row.image_path));
    if row.is_defective == 1
        gt = logical(imread(fullfile(repoRoot, row.mask_path)));
    else
        gt = false(size(raw));
    end
    refGA = getFabricRef(refsByConfig.glcm_A, row.fabric_type);
    refGB = getFabricRef(refsByConfig.glcm_B, row.fabric_type);
    resGA = runDetectorStep1(raw, 'glcm', 'original', cfg, roiCfg, refGA);
    resGB = runDetectorStep1(raw, 'glcm', 'edge_connected', cfg, roiCfg, refGB);

    fig = figure('Visible', 'off', 'Position', [50, 50, 1400, 620], 'Color', 'w');
    subplot(3, 1, 1);
    imshow(buildOverviewOverlay(im2double(raw), true(size(raw)), resGB.effectiveROI, gt), ...
        'InitialMagnification', 'fit');
    title(sprintf('GLCM Comparison: %s (GT=%d px, New ROI left=%d)', ...
        id, nnz(gt), resGB.roiInfo.leftCut), 'Interpreter', 'none');

    subplot(3, 1, 2);
    imshow(resGA.score, [0, max(5, max(resGA.score(:)))], 'InitialMagnification', 'fit');
    colormap(gca, parula);
    title(sprintf('GLCM Config A (Full-Image Cal) | TP=%d FP=%d maxScore=%.2f', ...
        nnz(resGA.mask & gt), nnz(resGA.mask & ~gt), max(resGA.score(:))));

    subplot(3, 1, 3);
    imshow(resGB.score, [0, max(5, max(resGB.score(:)))], 'InitialMagnification', 'fit');
    colormap(gca, parula);
    title(sprintf('GLCM Config B (Edge-Connected ROI Cal) | TP=%d FP=%d maxScore=%.2f', ...
        nnz(resGB.mask & gt), nnz(resGB.mask & ~gt), max(resGB.score(:))));

    outPath = fullfile(figDir, sprintf('step1_glcm_%s.png', id));
    exportgraphics(fig, outPath, 'Resolution', 150);
    close(fig);
    generatedFiles(end + 1, 1) = string(outPath); %#ok<AGROW>
end
end

function ref = getFabricRef(refs, fabricType)
idx = find(string({refs.fabricType}) == fabricType, 1);
ref = refs(idx);
end

function rgb = buildOverviewOverlay(grayImg, roiOld, roiNew, gt)
rgb = cat(3, grayImg, grayImg, grayImg);
% Tint region excluded by New ROI in soft cyan-blue.
exclNew = ~roiNew;
rgb(:, :, 1) = rgb(:, :, 1) .* (~exclNew) + (0.45 * grayImg) .* exclNew;
rgb(:, :, 2) = rgb(:, :, 2) .* (~exclNew) + (0.65 * grayImg) .* exclNew;
rgb(:, :, 3) = rgb(:, :, 3) .* (~exclNew) + min(1, 0.85 * grayImg + 0.15) .* exclNew;
% Highlight GT (dilated slightly for visibility on wide 4096-px strip).
if any(gt(:))
    gtVis = imdilate(gt, ones(5, 5));
    rgb(:, :, 1) = rgb(:, :, 1) .* (~gtVis);
    rgb(:, :, 2) = rgb(:, :, 2) .* (~gtVis) + double(gtVis);
    rgb(:, :, 3) = rgb(:, :, 3) .* (~gtVis);
end
% Highlight any pixel excluded by old ROI only in faint red border.
exclOldOnly = ~roiOld & roiNew;
if any(exclOldOnly(:))
    rgb(:, :, 1) = min(1, rgb(:, :, 1) + 0.18 * double(exclOldOnly));
end
end

function rgb = buildZoomGtOverlay(grayCrop, gtCrop, roiCrop)
rgb = cat(3, grayCrop, grayCrop, grayCrop);
excl = ~roiCrop;
rgb(:, :, 3) = min(1, rgb(:, :, 3) + 0.20 * double(excl));
retained = gtCrop & roiCrop;
lost = gtCrop & ~roiCrop;
if any(retained(:))
    bRet = bwperim(retained) | retained;
    rgb(:, :, 1) = rgb(:, :, 1) .* (~bRet) + 0.10 * double(bRet);
    rgb(:, :, 2) = rgb(:, :, 2) .* (~bRet) + 0.95 * double(bRet);
    rgb(:, :, 3) = rgb(:, :, 3) .* (~bRet) + 0.10 * double(bRet);
end
if any(lost(:))
    rgb(:, :, 1) = rgb(:, :, 1) .* (~lost) + 1.0 * double(lost);
    rgb(:, :, 2) = rgb(:, :, 2) .* (~lost) + 0.0 * double(lost);
    rgb(:, :, 3) = rgb(:, :, 3) .* (~lost) + 1.0 * double(lost);
end
end

function rgb = buildPredOverlay(grayCrop, gtCrop, rawCrop, predCrop)
rgb = cat(3, grayCrop, grayCrop, grayCrop);
tp = predCrop & gtCrop;
fp = predCrop & ~gtCrop;
fn = ~predCrop & gtCrop;
rawOnly = rawCrop & ~predCrop;

% Blue = removed by postprocessing, Green = FN, Red = FP, Yellow = TP.
if any(rawOnly(:))
    rgb(:, :, 1) = rgb(:, :, 1) .* (~rawOnly) + 0.15 * double(rawOnly);
    rgb(:, :, 2) = rgb(:, :, 2) .* (~rawOnly) + 0.35 * double(rawOnly);
    rgb(:, :, 3) = rgb(:, :, 3) .* (~rawOnly) + 0.95 * double(rawOnly);
end
if any(fn(:))
    rgb(:, :, 1) = rgb(:, :, 1) .* (~fn) + 0.10 * double(fn);
    rgb(:, :, 2) = rgb(:, :, 2) .* (~fn) + 0.85 * double(fn);
    rgb(:, :, 3) = rgb(:, :, 3) .* (~fn) + 0.10 * double(fn);
end
if any(fp(:))
    rgb(:, :, 1) = rgb(:, :, 1) .* (~fp) + 0.95 * double(fp);
    rgb(:, :, 2) = rgb(:, :, 2) .* (~fp) + 0.15 * double(fp);
    rgb(:, :, 3) = rgb(:, :, 3) .* (~fp) + 0.15 * double(fp);
end
if any(tp(:))
    rgb(:, :, 1) = rgb(:, :, 1) .* (~tp) + 1.00 * double(tp);
    rgb(:, :, 2) = rgb(:, :, 2) .* (~tp) + 0.95 * double(tp);
    rgb(:, :, 3) = rgb(:, :, 3) .* (~tp) + 0.10 * double(tp);
end
end

function v = zeroIfNan(x)
if isnan(x)
    v = 0;
else
    v = x;
end
end
