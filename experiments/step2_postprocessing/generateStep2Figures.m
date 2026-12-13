function generatedFiles = generateStep2Figures( ...
    evalTable, rawImages, gtMasks, cacheB, shortlistedCfgsB, figDir)
%GENERATESTEP2FIGURES Generate representative Step 2 diagnostic PNG figures.
% Shows original image, GT, DoG score map, raw threshold mask, P0 original
% cleaned mask, P1 best morphology, P2 best hysteresis, P3 best confidence
% filter, P4 combined/selected overlay, and lost/recovered TP vs FP pixels.

if ~isfolder(figDir)
    mkdir(figDir);
end

% Representative cases covering small recovery, thin/fragmented, near-edge,
% oversized halo, unresolved large defect, and normal false-alarm checks.
caseList = { ...
    '0030_019_02', 'Small defect recovery (GT=12 px)'; ...
    '0032_019_02', 'Small defect recovery (GT=10 px)'; ...
    '0033_019_02', 'Small defect recovery (GT=14 px)'; ...
    '0109_025_03', 'Small warp ball recovery (GT=12 px)'; ...
    '0094_027_05', 'Near-edge knot (W=3796, GT=265 px)'; ...
    '0092_030_01', 'Near-edge nep + Fabric 01 margin (GT=293 px)'; ...
    '0002_002_00', 'Thin fragmented broken end (GT=1208 px)'; ...
    '0016_006_02', 'Oversized DoG halo check (GT=2375 px)'; ...
    '0102_010_03', 'Unresolved large broken pick (GT=30545 px)'; ...
    '0006_000_05', 'Normal image false-alarm check (Fabric 05)'; ...
    '0013_000_05', 'Normal image clean check (Fabric 05)' ...
    };

generatedFiles = strings(0, 1);

for idx = 1:size(caseList, 1)
    id = string(caseList{idx, 1});
    label = caseList{idx, 2};
    j = find(evalTable.image_id == id, 1);
    if isempty(j)
        continue;
    end

    raw = im2double(rawImages{j});
    gt = gtMasks{j};
    score = cacheB(j).score;
    thr = cacheB(j).threshold;
    effROI = cacheB(j).effectiveROI;
    [H, W] = size(raw);

    % Run shortlisted P0, P1, P2, P3, P4 on Config B.
    [mP0, dP0] = postprocessStep2(score, thr, effROI, shortlistedCfgsB.P0);
    [mP1, ~] = postprocessStep2(score, thr, effROI, shortlistedCfgsB.P1);
    [mP2, ~] = postprocessStep2(score, thr, effROI, shortlistedCfgsB.P2);
    [mP3, ~] = postprocessStep2(score, thr, effROI, shortlistedCfgsB.P3);
    [mP4, ~] = postprocessStep2(score, thr, effROI, shortlistedCfgsB.P4);
    mRaw = dP0.baseRawMask;

    % Determine zoom window (native close-up for small defects, region context otherwise).
    if any(gt(:))
        [rG, cG] = find(gt);
        rMid = round(mean(rG));
        cMid = round(mean(cG));
        if nnz(gt) < 40
            halfW = 72;
            halfH = 56;
        else
            halfW = max(140, round(0.65 * (max(cG) - min(cG) + 1)) + 60);
            halfH = H;
        end
        z1 = max(1, cMid - halfW);
        z2 = min(W, cMid + halfW);
        y1 = max(1, rMid - halfH);
        y2 = min(H, rMid + halfH);
    else
        % Normal image: center on any predicted pixel in P4 or P0, else left-mid.
        focusMask = mP4 | mP0 | mP1 | mP2 | mP3;
        if any(focusMask(:))
            [~, cF] = find(focusMask);
            cMid = round(mean(cF));
            z1 = max(1, cMid - 200);
            z2 = min(W, cMid + 200);
        else
            z1 = 1;
            z2 = min(W, 600);
        end
        y1 = 1;
        y2 = H;
    end

    fig = figure('Visible', 'off', 'Position', [40, 40, 1480, 960], 'Color', 'w');

    % Row 1: Full-strip context with GT (green) and P4 prediction (red/yellow).
    subplot(4, 3, [1, 2, 3]);
    imshow(makeFullStripOverlay(raw, effROI, gt, mP4), 'InitialMagnification', 'fit');
    title(sprintf('%s — %s | GT=%d px | Full Strip (Cyan tint=excluded ROI, Green=GT, Red/Yellow=P4)', ...
        id, label, nnz(gt)), 'Interpreter', 'none', 'FontSize', 10);

    % Row 2, Col 1: Zoomed original image + GT contour.
    subplot(4, 3, 4);
    imshow(makeGtZoomOverlay(raw(y1:y2, z1:z2), gt(y1:y2, z1:z2)), 'InitialMagnification', 'fit');
    title(sprintf('Original + GT (rows %d..%d, cols %d..%d)', y1, y2, z1, z2), 'FontSize', 9);

    % Row 2, Col 2: Normalized DoG score map (consistent 0..2.5*T display range).
    subplot(4, 3, 5);
    imshow(score(y1:y2, z1:z2) / max(thr, 1e-12), [0, 2.5], 'InitialMagnification', 'fit');
    colormap(gca, parula);
    title(sprintf('Normalized DoG Score S/T (T=%.4f, scale [0, 2.5])', thr), 'FontSize', 9);

    % Row 2, Col 3: Raw threshold mask (S > T).
    subplot(4, 3, 6);
    imshow(makeMaskDiffOverlay(raw(y1:y2, z1:z2), gt(y1:y2, z1:z2), mRaw(y1:y2, z1:z2)), ...
        'InitialMagnification', 'fit');
    title(sprintf('Raw S>T | TP=%d FP=%d (Yellow=TP, Red=FP, Green=FN)', ...
        nnz(mRaw & gt), nnz(mRaw & ~gt)), 'FontSize', 9);

    % Row 3, Col 1: P0 Original cleaned mask.
    subplot(4, 3, 7);
    imshow(makeMaskDiffOverlay(raw(y1:y2, z1:z2), gt(y1:y2, z1:z2), mP0(y1:y2, z1:z2)), ...
        'InitialMagnification', 'fit');
    title(sprintf('P0 Original | TP=%d FP=%d IoU=%.3f', ...
        nnz(mP0 & gt), nnz(mP0 & ~gt), safeIoU(mP0, gt)), 'FontSize', 9);

    % Row 3, Col 2: P1 Best simple morphology.
    subplot(4, 3, 8);
    imshow(makeMaskDiffOverlay(raw(y1:y2, z1:z2), gt(y1:y2, z1:z2), mP1(y1:y2, z1:z2)), ...
        'InitialMagnification', 'fit');
    title(sprintf('P1 %s | TP=%d FP=%d IoU=%.3f', ...
        shortlistedCfgsB.P1.name, nnz(mP1 & gt), nnz(mP1 & ~gt), safeIoU(mP1, gt)), ...
        'Interpreter', 'none', 'FontSize', 8.5);

    % Row 3, Col 3: P2 Best hysteresis.
    subplot(4, 3, 9);
    imshow(makeMaskDiffOverlay(raw(y1:y2, z1:z2), gt(y1:y2, z1:z2), mP2(y1:y2, z1:z2)), ...
        'InitialMagnification', 'fit');
    title(sprintf('P2 %s | TP=%d FP=%d IoU=%.3f', ...
        shortlistedCfgsB.P2.name, nnz(mP2 & gt), nnz(mP2 & ~gt), safeIoU(mP2, gt)), ...
        'Interpreter', 'none', 'FontSize', 8.5);

    % Row 4, Col 1: P3 Best confidence-aware filter.
    subplot(4, 3, 10);
    imshow(makeMaskDiffOverlay(raw(y1:y2, z1:z2), gt(y1:y2, z1:z2), mP3(y1:y2, z1:z2)), ...
        'InitialMagnification', 'fit');
    title(sprintf('P3 %s | TP=%d FP=%d IoU=%.3f', ...
        shortlistedCfgsB.P3.name, nnz(mP3 & gt), nnz(mP3 & ~gt), safeIoU(mP3, gt)), ...
        'Interpreter', 'none', 'FontSize', 8.5);

    % Row 4, Col 2: P4 Combined candidate.
    subplot(4, 3, 11);
    imshow(makeMaskDiffOverlay(raw(y1:y2, z1:z2), gt(y1:y2, z1:z2), mP4(y1:y2, z1:z2)), ...
        'InitialMagnification', 'fit');
    title(sprintf('P4 %s | TP=%d FP=%d IoU=%.3f', ...
        shortlistedCfgsB.P4.name, nnz(mP4 & gt), nnz(mP4 & ~gt), safeIoU(mP4, gt)), ...
        'Interpreter', 'none', 'FontSize', 8.5);

    % Row 4, Col 3: Recovery comparison (Cyan=TP recovered by P4 vs P0, Magenta=TP lost vs P0).
    subplot(4, 3, 12);
    imshow(makeRecoveryOverlay(raw(y1:y2, z1:z2), gt(y1:y2, z1:z2), ...
        mP0(y1:y2, z1:z2), mP4(y1:y2, z1:z2)), 'InitialMagnification', 'fit');
    recTP = nnz((mP4 & gt) & ~(mP0 & gt));
    lostTP = nnz((mP0 & gt) & ~(mP4 & gt));
    title(sprintf('P4 vs P0 Diff | +TP=%d (Cyan), -TP=%d (Magenta), Yellow=Both TP, Red=P4 FP', ...
        recTP, lostTP), 'FontSize', 8.5);

    outPath = fullfile(figDir, sprintf('step2_diag_%s.png', id));
    exportgraphics(fig, outPath, 'Resolution', 150);
    close(fig);
    generatedFiles(end + 1, 1) = string(outPath); %#ok<AGROW>
end
end

function val = safeIoU(pred, gt)
tp = nnz(pred & gt);
u = nnz(pred | gt);
if u > 0
    val = tp / u;
else
    val = 0;
end
end

function rgb = makeFullStripOverlay(grayImg, effROI, gt, pred)
rgb = cat(3, grayImg, grayImg, grayImg);
excl = ~effROI;
rgb(:, :, 3) = min(1, rgb(:, :, 3) + 0.18 * double(excl));
if any(gt(:))
    gVis = imdilate(gt, ones(5, 5));
    rgb(:, :, 1) = rgb(:, :, 1) .* (~gVis);
    rgb(:, :, 2) = rgb(:, :, 2) .* (~gVis) + double(gVis);
    rgb(:, :, 3) = rgb(:, :, 3) .* (~gVis);
end
if any(pred(:))
    pVis = imdilate(pred, ones(5, 5));
    rgb(:, :, 1) = rgb(:, :, 1) .* (~pVis) + double(pVis);
    rgb(:, :, 3) = rgb(:, :, 3) .* (~pVis);
end
end

function rgb = makeGtZoomOverlay(grayCrop, gtCrop)
rgb = cat(3, grayCrop, grayCrop, grayCrop);
if any(gtCrop(:))
    perim = bwperim(gtCrop);
    rgb(:, :, 1) = rgb(:, :, 1) .* (~perim);
    rgb(:, :, 2) = rgb(:, :, 2) .* (~perim) + double(perim);
    rgb(:, :, 3) = rgb(:, :, 3) .* (~perim);
end
end

function rgb = makeMaskDiffOverlay(grayCrop, gtCrop, predCrop)
rgb = cat(3, grayCrop, grayCrop, grayCrop);
tp = predCrop & gtCrop;
fp = predCrop & ~gtCrop;
fn = ~predCrop & gtCrop;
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

function rgb = makeRecoveryOverlay(grayCrop, gtCrop, mOld, mNew)
rgb = cat(3, grayCrop, grayCrop, grayCrop);
bothTP = mOld & mNew & gtCrop;
recTP = (~mOld) & mNew & gtCrop;
lostTP = mOld & (~mNew) & gtCrop;
newFP = mNew & ~gtCrop;
if any(newFP(:))
    rgb(:, :, 1) = rgb(:, :, 1) .* (~newFP) + 0.90 * double(newFP);
    rgb(:, :, 2) = rgb(:, :, 2) .* (~newFP) + 0.15 * double(newFP);
    rgb(:, :, 3) = rgb(:, :, 3) .* (~newFP) + 0.15 * double(newFP);
end
if any(bothTP(:))
    rgb(:, :, 1) = rgb(:, :, 1) .* (~bothTP) + 1.00 * double(bothTP);
    rgb(:, :, 2) = rgb(:, :, 2) .* (~bothTP) + 0.95 * double(bothTP);
    rgb(:, :, 3) = rgb(:, :, 3) .* (~bothTP) + 0.10 * double(bothTP);
end
if any(recTP(:))
    rgb(:, :, 1) = rgb(:, :, 1) .* (~recTP) + 0.00 * double(recTP);
    rgb(:, :, 2) = rgb(:, :, 2) .* (~recTP) + 0.95 * double(recTP);
    rgb(:, :, 3) = rgb(:, :, 3) .* (~recTP) + 1.00 * double(recTP);
end
if any(lostTP(:))
    rgb(:, :, 1) = rgb(:, :, 1) .* (~lostTP) + 1.00 * double(lostTP);
    rgb(:, :, 2) = rgb(:, :, 2) .* (~lostTP) + 0.00 * double(lostTP);
    rgb(:, :, 3) = rgb(:, :, 3) .* (~lostTP) + 1.00 * double(lostTP);
end
end
