function visualizeResults(raw, result, gt)
%VISUALIZERESULTS Display the pipeline stages and optional pixel comparison.

original = im2double(raw);
hasGroundTruth = ~isempty(gt);
if hasGroundTruth
    metrics = evaluateMetrics(result.mask, gt);
end

fig = figure('Name', 'Fabric defect detection', 'NumberTitle', 'off');
colormap(fig, gray(256));
rows = 3;
if hasGroundTruth
    rows = 4;
end
layout = tiledlayout(fig, rows, 2, 'TileSpacing', 'compact', 'Padding', 'compact');

ax = nexttile(layout);
imshow(original, 'Parent', ax);
title(ax, 'Original');
ax = nexttile(layout);
imshow(result.processed, 'Parent', ax);
title(ax, 'Preprocessed');
ax = nexttile(layout);
imshow(result.score, [], 'Parent', ax);
if isfield(result,'scoreTitle')
    title(ax,result.scoreTitle);
else
    title(ax,'Score map');
end
ax = nexttile(layout);
imshow(result.rawMask, 'Parent', ax);
title(ax, 'Raw mask');
ax = nexttile(layout);
imshow(result.mask, 'Parent', ax);
title(ax, 'Final mask');

ax = nexttile(layout);
red = cat(3, ones(size(result.mask)), zeros(size(result.mask)), zeros(size(result.mask)));
showOverlay(ax, original, red, result.mask);
title(ax, 'Final mask overlay');

if hasGroundTruth
    ax = nexttile(layout);
    imshow(gt, 'Parent', ax);
    title(ax, 'Ground truth');
    tp = result.mask & gt;
    fp = result.mask & ~gt;
    fn = ~result.mask & gt;
    ax = nexttile(layout);
    showOverlay(ax, original, double(cat(3, fp, tp, fn)), tp | fp | fn);
    values = sprintf('Precision %s | Recall %s | F1 %s | IoU %s', ...
        metricText(metrics.precision), metricText(metrics.recall), ...
        metricText(metrics.f1), metricText(metrics.iou));
    title(ax, {'TP green | FP red | FN blue', values});
end
end

function showOverlay(ax, original, colors, mask)
%SHOWOVERLAY Blend colors over the selected pixels of the original image.

imshow(original, 'Parent', ax);
hold(ax, 'on');
image(ax, colors, 'AlphaData', 0.5 * double(mask));
hold(ax, 'off');
end

function label = metricText(value)
%METRICTEXT Format a metric for display.

if isnan(value)
    label = 'n/a';
else
    label = sprintf('%.3f', value);
end
end
