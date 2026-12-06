function manifest = prepareDataset(mode)
%PREPAREDATASET Audit local AFID data and finalize after visual approval.
% prepareDataset() writes diagnostics and exclusions before partitioning.
% prepareDataset('approved') writes binary masks and the manifest after review.

if nargin == 0
    mode = 'audit';
end
if ~strcmp(mode, 'audit') && ~strcmp(mode, 'approved')
    error('prepareDataset:InvalidMode', 'Use audit or approved.');
end

repoRoot = fileparts(fileparts(mfilename('fullpath')));
datasetRoot = fullfile(repoRoot, 'dataset');
originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(repoRoot, 'config'));
cfg = defaultConfig();

[defective, defectIssues] = listPngs(datasetRoot, 'defective');
[normal, normalIssues] = listPngs(datasetRoot, 'non_defective');
[masks, maskIssues] = listPngs(datasetRoot, 'ground_truth');
issues = [defectIssues; normalIssues; maskIssues];
fprintf('Local PNG files: %d defective, %d defect-free, %d masks.\n', ...
    numel(defective), numel(normal), numel(masks));

image_path = sort([defective; normal]);
is_defective = startsWith(image_path, "dataset/defective/");
imageCount = numel(image_path);
image_id = strings(imageCount, 1);
fabric_type = strings(imageCount, 1);
mask_path = strings(imageCount, 1);
imageSizes = NaN(imageCount, 2);
duplicateGroup = (1:imageCount)';
pixelSums = NaN(imageCount, 1);
usedMasks = false(numel(masks), 1);
exclusionReason = strings(imageCount, 1);
sourceRows = cell(imageCount, 1);
candidateMasks = cell(imageCount, 1);
statNames = {'width','height','palette_entries','gray_min','gray_max', ...
    'gray_levels','gray_zero','gray_white','alpha_min','alpha_max','alpha_levels', ...
    'alpha_zero','alpha_nonopaque_background','alpha_nonopaque_positive_gray', ...
    'positive_gray_with_zero_alpha','candidate_pixels','candidate_percent'};
maskStats = nan(numel(masks), numel(statNames));
exactMatches = 0;

for i = 1:imageCount
    [~, stem] = fileparts(image_path(i));
    image_id(i) = stem;
    % Capture codes as text so leading zeros are preserved.
    codes = regexp(stem, '^\d{4}_(\d{3})_(\d{2})$', 'tokens', 'once');
    if image_path(i) == "dataset/non_defective/0018_00_01.png"
        exclusionReason(i) = "Nonstandard filename and defect-free identity unverified";
    elseif isempty(codes)
        issues(end+1, 1) = "Unexpected image name: " + image_path(i);
    else
        fabric_type(i) = codes{2};
        if is_defective(i) ~= (codes{1} ~= "000")
            issues(end+1, 1) = "Defect code disagrees with directory: " + image_path(i);
        end
    end
    if any(image_id(1:i-1) == stem)
        issues(end+1, 1) = "Duplicate image identifier: " + stem;
    end

    try
        [pixels, colors, alpha] = readPng(repoRoot, image_path(i));
        imageSizes(i, :) = [size(pixels, 1), size(pixels, 2)];
        % A pixel sum finds candidates quickly. Only an exact comparison confirms a duplicate.
        pixelSums(i) = sum(pixels, 'all', 'double');
        candidates = find(pixelSums(1:i-1) == pixelSums(i));
        for j = candidates'
            [previous, previousColors, previousAlpha] = readPng(repoRoot, image_path(j));
            if isequal(pixels, previous) && isequal(colors, previousColors) ...
                    && isequal(alpha, previousAlpha)
                duplicateGroup(i) = duplicateGroup(j);
                fprintf('Identical image content: %s and %s.\n', image_path(j), image_path(i));
                if exclusionReason(i) == "" && exclusionReason(j) == "" ...
                        && (fabric_type(i) ~= fabric_type(j) || is_defective(i) ~= is_defective(j))
                    issues(end+1, 1) = "Identical images have inconsistent labels or fabric codes: " ...
                        + image_id(j) + " and " + stem;
                end
                break;
            end
        end
    catch exception
        issues(end+1, 1) = "Cannot inspect " + image_path(i) + ": " + exception.message;
    end

end

for i = find(is_defective)'
    stem = image_id(i);
    prefix = "dataset/ground_truth/" + stem + "_mask";
    standard = masks == prefix + ".png";
    exactMatches = exactMatches + nnz(standard);
    if any(stem == ["0044_019_04", "0097_030_03"])
        match = find(ismember(masks, prefix + ["1.png", "2.png"]));
        if numel(match) ~= 2 || any(standard)
            issues(end+1, 1) = "Expected only _mask1.png and _mask2.png for " + stem;
            continue;
        end
    else
        match = find(standard);
        if isempty(match) && stem == "0100_025_08" && ~any(fabric_type == "08" & ~is_defective)
            exclusionReason(i) = "Missing annotation and no defect-free reference image for fabric 08";
            continue;
        elseif numel(match) ~= 1
            issues(end+1, 1) = "Expected exactly one mask at " + prefix + ".png";
            continue;
        end
    end
    usedMasks(match) = true;
    sourceRows{i} = match;
    if any(isnan(imageSizes(i, :)))
        continue;
    end
    combined = false(imageSizes(i, :));
    for j = match'
        try
            [pixels, colors, alpha] = readPng(repoRoot, masks(j));
            [binary, ~, maskStats(j, :)] = inspectMask(pixels, colors, alpha);
            if ~isequal(size(binary), size(combined))
                error('prepareDataset:MaskSizeMismatch', 'Image and mask dimensions differ.');
            end
            if ~any(binary(:)) && stem == "0106_010_03" && isempty(colors) && isempty(alpha)
                exclusionReason(i) = "Source annotation is entirely black with no palette or alpha";
            elseif ~any(binary(:)) || all(binary(:))
                error('prepareDataset:InvalidMaskArea', 'Expected foreground and background.');
            end
            combined = combined | binary; % Union of independently inspected components.
        catch exception
            issues(end+1, 1) = masks(j) + ": " + exception.message;
        end
    end
    candidateMasks{i} = combined;
    if numel(match) > 1
        fprintf('%s: OR union has %d candidate foreground pixels.\n', stem, nnz(combined));
    end
    mask_path(i) = "dataset/ground_truth_binary/" + stem + "_mask.png";
end
issues = [issues; "Unexpected or unmatched mask: " + masks(~usedMasks)];

accepted = exclusionReason == "";
for fabric = unique(fabric_type(accepted & fabric_type ~= ""))'
    if ~any(accepted & fabric_type == fabric & ~is_defective)
        issues(end+1, 1) = "No defect-free image available for fabric " + fabric;
    end
end
fprintf('Exact image-mask filename matches: %d of %d defective images.\n', ...
    exactMatches, numel(defective));
if ~isempty(issues)
    error('prepareDataset:ValidationFailed', ...
        'Found %d validation issues. The manifest was not changed.\n%s', ...
        numel(issues), char(join(issues, newline)));
end

fprintf('Accepted candidates: %d defective, %d defect-free. Excluded: %d.\n', ...
    nnz(accepted & is_defective), nnz(accepted & ~is_defective), nnz(~accepted));
exclusions = table(image_id(~accepted), exclusionReason(~accepted), ...
    'VariableNames', {'image_id', 'reason'});
writeCsv(sortrows(exclusions, 'image_id'), datasetRoot, 'exclusions.csv');
outputFolder = fullfile(datasetRoot, 'ground_truth_binary');
if ~isfolder(outputFolder)
    mkdir(outputFolder);
end
if strcmp(mode, 'audit')
    writeDiagnostics(repoRoot, masks, maskStats, statNames, ...
        sourceRows, candidateMasks, image_path, accepted);
    manifest = table();
    fprintf('Review diagnostics before calling prepareDataset(''approved'').\n');
    return;
end

split = splitImages(fabric_type(accepted), is_defective(accepted), ...
    duplicateGroup(accepted), cfg.experiment);
% Sort by the full image ID for stable CSV row order.
manifest = sortrows(table(image_id(accepted), image_path(accepted), mask_path(accepted), ...
    fabric_type(accepted), is_defective(accepted), split, 'VariableNames', ...
    {'image_id','image_path','mask_path','fabric_type','is_defective','split'}), 'image_id');
writeCsv(manifest, datasetRoot, 'manifest.csv', ...
    @() saveBinaryMasks(repoRoot, mask_path, candidateMasks, accepted & is_defective));
fprintf('Canonical masks verified: %d.\n', nnz(accepted & is_defective));
fprintf('Partition counts: %d dev, %d test.\n', nnz(split == "dev"), nnz(split == "test"));
end

function [files, issues] = listPngs(datasetRoot, folder)
folderPath = fullfile(datasetRoot, folder);
files = strings(0, 1);
issues = strings(0, 1);
if ~isfolder(folderPath)
    issues = "Missing dataset directory: dataset/" + folder;
    return;
end

% dir lists only the immediate folder. Flag nested folders for manual review.
entries = dir(folderPath);
for i = 1:numel(entries)
    name = string(entries(i).name);
    relativePath = "dataset/" + folder + "/" + name;
    if entries(i).isdir
        if name ~= "." && name ~= ".."
            issues(end+1, 1) = "Unexpected nested directory: " + relativePath;
        end
    elseif endsWith(name, ".png", 'IgnoreCase', true)
        files(end+1, 1) = relativePath;
        if ~endsWith(name, ".png")
            issues(end+1, 1) = "Expected lowercase .png extension: " + relativePath;
        end
    end
end
if isempty(files)
    issues(end+1, 1) = "No PNG files in dataset/" + folder;
end
end

function [pixels, colors, alpha] = readPng(repoRoot, relativePath)
parts = cellstr(split(relativePath, "/"));
filename = fullfile(repoRoot, parts{:});
info = imfinfo(filename);
if ~isscalar(info) || ~strcmp(info.Format, 'png')
    error('prepareDataset:InvalidFormat', 'Expected one PNG image.');
end
% imread decodes pixels and returns any palette and transparency separately.
[pixels, colors, alpha] = imread(filename);
end

function [binary, gray, stats] = inspectMask(pixels, colors, alpha)
if ~isempty(colors)
    pixels = ind2rgb(pixels, colors); % Look up the actual colors of indexed pixels.
end
if size(pixels, 3) == 3
    if ~isequal(pixels(:,:,1), pixels(:,:,2)) || ~isequal(pixels(:,:,1), pixels(:,:,3))
        error('prepareDataset:ColorMask', 'Color channels differ; inspect the annotation.');
    end
    pixels = pixels(:,:,1);
end
gray = pixels;
positive = gray > 0;
binary = positive;
alphaStats = [NaN NaN 0 0 0 0 0];
if ~isempty(alpha)
    if ~isequal(size(alpha), size(gray))
        error('prepareDataset:AlphaSizeMismatch', 'Alpha and grayscale dimensions differ.');
    end
    transparent = alpha == 0;
    nonopaque = alpha < fullIntensity(alpha);
    alphaStats = [double(min(alpha(:))), double(max(alpha(:))), numel(unique(alpha)), ...
        nnz(transparent), nnz(nonopaque & ~positive), nnz(nonopaque & positive), ...
        nnz(transparent & positive)];
    if ~any(positive(:)) && numel(unique(alpha)) > 1
        error('prepareDataset:AmbiguousAlpha', 'Alpha may itself encode the annotation.');
    end
    if any(transparent(:))
        if ~any(~positive(:)) || any(alpha(~positive) > 0)
            error('prepareDataset:AmbiguousAlpha', 'Zero alpha without a consistently transparent zero-gray background.');
        end
        % Only visible positive gray contributes when the zero-gray background is transparent.
        binary = positive & ~transparent;
    end
end
stats = [size(gray, 2), size(gray, 1), size(colors, 1), ...
    double(min(gray(:))), double(max(gray(:))), numel(unique(gray)), ...
    nnz(~positive), nnz(gray == fullIntensity(gray)), alphaStats, ...
    nnz(binary), 100 * nnz(binary) / numel(binary)];
end

function maximum = fullIntensity(pixels)
maximum = 1;
if isinteger(pixels)
    maximum = double(intmax(class(pixels)));
end
end

function writeDiagnostics(repoRoot, masks, stats, statNames, sourceRows, candidates, imagePaths, accepted)
output = fullfile(repoRoot, 'results', 'figures', 'afid_annotation_qc');
if ~isfolder(output)
    mkdir(output);
end
audit = table(masks, 'VariableNames', {'mask_path'});
writetable([audit array2table(stats, 'VariableNames', statNames)], ...
    fullfile(output, 'mask_audit.csv'));

% Show ordinary binary, nonwhite grayscale, the largest region, and key AFID exceptions.
ordinary = find(stats(:,6) == 2 & stats(:,8) > 0 & stats(:,16) > 0, 1);
grayscale = find(stats(:,6) > 2 & stats(:,8) == 0 & stats(:,11) == 0, 1);
[~, largest] = max(stats(:,17));
special = find(contains(masks, ["0081_006_04", "0094_027_05", "0044_019_04", "0097_030_03"]));
selected = unique([ordinary; grayscale; largest; special]);
for j = selected'
    owner = find(cellfun(@(indices) any(indices == j), sourceRows), 1);
    if isempty(owner) || ~accepted(owner)
        continue;
    end
    [raw, rawMap] = readPng(repoRoot, imagePaths(owner));
    [pixels, colors, alpha] = readPng(repoRoot, masks(j));
    [binary, gray] = inspectMask(pixels, colors, alpha);
    [~, name] = fileparts(masks(j));
    savePreview(fullfile(output, name + "_qc.png"), name, raw, rawMap, ...
        gray, alpha, binary, candidates{owner}, numel(sourceRows{owner}) > 1);
end
fprintf('Diagnostics saved in results/figures/afid_annotation_qc/.\n');
end

function savePreview(filename, name, raw, rawMap, gray, alpha, binary, combined, multiple)
fig = figure('Visible', 'off', 'Color', 'white', 'Position', [20 20 1250 850]);
closeFigure = onCleanup(@() close(fig));
tiles = tiledlayout(fig, 3, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
title(tiles, name, 'Interpreter', 'none');
if ~isempty(rawMap)
    raw = ind2rgb(raw, rawMap);
end
grayScale = [0 fullIntensity(gray)];
rawScale = [0 fullIntensity(raw)];
[rows, columns] = find(combined);
% Zoom annotation panels for inspection while keeping a full fabric panel.
xRange = [max(0.5, min(columns)-55) min(size(gray,2)+0.5, max(columns)+55)];
yRange = [max(0.5, min(rows)-55) min(size(gray,1)+0.5, max(rows)+55)];
ax = nexttile(tiles);
showPixels(ax, raw, rawScale, 'Original fabric (full image)');
ax = nexttile(tiles);
showPixels(ax, gray, grayScale, 'Original annotation (detail)');
xlim(ax, xRange); ylim(ax, yRange);
ax = nexttile(tiles);
if isempty(alpha)
    axis(ax, 'off');
    title(ax, 'No alpha channel');
else
    showPixels(ax, alpha, [0 fullIntensity(alpha)], 'Original alpha (detail)');
    xlim(ax, xRange); ylim(ax, yRange);
end
ax = nexttile(tiles);
showPixels(ax, binary, [0 1], sprintf('Component candidate (%d pixels)', nnz(binary)));
xlim(ax, xRange); ylim(ax, yRange);
ax = nexttile(tiles);
overlayTitle = 'Candidate overlay (detail)';
if multiple
    overlayTitle = sprintf('OR union overlay (%d pixels)', nnz(combined));
end
showPixels(ax, raw, rawScale, overlayTitle);
hold(ax, 'on');
red = cat(3, ones(size(combined)), zeros(size(combined)), zeros(size(combined)));
image(ax, red, 'AlphaData', 0.45 * double(combined));
xlim(ax, xRange); ylim(ax, yRange);
ax = nexttile(tiles);
histogram(ax, double(gray(:)), 'BinLimits', grayScale, 'NumBins', 64);
set(ax, 'YScale', 'log');
title(ax, 'Raw annotation histogram');
xlabel(ax, 'Pixel value'); ylabel(ax, 'Count (log scale)');
exportgraphics(tiles, filename, 'Resolution', 120);
end

function showPixels(ax, pixels, scale, heading)
imagesc(ax, pixels, scale);
axis(ax, 'image', 'off');
colormap(ax, gray(256));
title(ax, heading);
end

function saveBinaryMasks(repoRoot, paths, candidates, selected)
for i = find(selected)'
    filename = fullfile(repoRoot, paths(i));
    if ~isfile(filename)
        imwrite(candidates{i}, filename);
    end
    [pixels, colors, alpha] = readPng(repoRoot, paths(i));
    if ~islogical(pixels) || ~isempty(colors) || ~isempty(alpha) ...
            || ~isequal(pixels, candidates{i})
        error('prepareDataset:BinaryMaskReadback', ...
            'Saved mask differs from the expected logical pixels: %s', paths(i));
    end
end
end

function split = splitImages(fabrics, isDefective, duplicateGroup, settings)
if abs(settings.developmentRatio + settings.testRatio - 1) > eps ...
        || settings.developmentRatio <= 0 || settings.testRatio <= 0
    error('prepareDataset:InvalidSplitRatios', 'Split ratios must be positive and sum to one.');
end
originalRng = rng;
restoreRng = onCleanup(@() rng(originalRng));
rng(settings.randomSeed, 'twister');
split = repmat("dev", numel(fabrics), 1);
for fabric = unique(fabrics)'
    for label = [false true]
        rows = find(fabrics == fabric & isDefective == label);
        groups = unique(duplicateGroup(rows));
        if numel(groups) < 2
            continue;
        end
        groups = groups(randperm(numel(groups)));
        groupSizes = zeros(size(groups));
        for i = 1:numel(groups)
            groupSizes(i) = nnz(duplicateGroup(rows) == groups(i));
        end
        % Choose the boundary closest to the desired image count, keeping both sets represented.
        devCounts = cumsum(groupSizes(1:end-1));
        target = round(settings.developmentRatio * numel(rows));
        [~, boundary] = min(abs(devCounts - target));
        testRows = rows(ismember(duplicateGroup(rows), groups(boundary+1:end)));
        split(testRows) = "test";
    end
end
end

function writeCsv(data, datasetRoot, name, beforePublish)
destination = fullfile(datasetRoot, name);
temporary = [tempname(datasetRoot) '.csv'];
removeTemporary = onCleanup(@() deleteTemporary(temporary));
writetable(data, temporary, 'Encoding', 'UTF-8');
alreadyExists = isfile(destination);
if alreadyExists
    windowsNewline = sprintf('\r\n');
    existing = replace(string(fileread(destination)), windowsNewline, newline);
    generated = replace(string(fileread(temporary)), windowsNewline, newline);
    if existing ~= generated
        if strcmp(name, 'manifest.csv')
            error('prepareDataset:ExistingManifest', 'Review the existing manifest before replacing it.');
        end
        error('prepareDataset:ExistingExclusions', 'Review the existing exclusions before replacing them.');
    end
end
if nargin == 4
    beforePublish();
end
if alreadyExists
    fprintf('Existing dataset/%s matches the generated table.\n', name);
else
    [ok, message] = movefile(temporary, destination);
    if ~ok
        error('prepareDataset:CsvWriteFailed', 'Cannot save %s: %s', name, message);
    end
    fprintf('Created dataset/%s.\n', name);
end
end

function deleteTemporary(filename)
if isfile(filename)
    delete(filename);
end
end
