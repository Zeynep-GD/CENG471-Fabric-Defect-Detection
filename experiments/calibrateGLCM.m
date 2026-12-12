function glcmReference = calibrateGLCM(cfg)
%CALIBRATEGLCM Pool local texture statistics for each fabric.
% Only normal development images contribute. An optional subset stays in memory.

elapsed = tic;
repoRoot = fileparts(fileparts(mfilename('fullpath')));
originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(repoRoot, 'src'));

manifestPath = fullfile(repoRoot, 'dataset', 'manifest.csv');
if ~isfile(manifestPath)
    error('calibrateGLCM:MissingManifest', 'The project dataset/manifest.csv is required.');
end
options = detectImportOptions(manifestPath, 'Delimiter', ',');
options = setvartype(options, {'image_id','image_path','fabric_type','split'}, 'string');
options = setvartype(options, 'is_defective', 'double');
manifest = readtable(manifestPath, options);
% Restrict the calibration image list before opening any image files.
development = manifest(manifest.split == "dev", :);
normal = sortrows(development(development.is_defective == 0, :), 'image_id');
subset = isfield(cfg.glcm, 'referenceImageIds');
if subset
    ids = string(cfg.glcm.referenceImageIds(:));
    if isempty(ids) || numel(unique(ids)) ~= numel(ids) || ~all(ismember(ids, normal.image_id))
        error('calibrateGLCM:InvalidSubset', 'Reference IDs must be unique normal development IDs.');
    end
    normal = normal(ismember(normal.image_id, ids), :);
end
fabricTypes = unique(development.fabric_type);
if isempty(fabricTypes) || any(ismissing(fabricTypes)) || ~all(ismember(fabricTypes, normal.fabric_type))
    error('calibrateGLCM:MissingNormalDevelopment', ...
        'Every development fabric must have at least one labeled normal development image.');
end

glcmReference = repmat(struct('fabricType', "", 'glcm', struct()), 1, numel(fabricTypes));
for f = 1:numel(fabricTypes)
    images = normal(normal.fabric_type == fabricTypes(f), :);
    imageFeatures = cell(height(images), 1);
    for j = 1:height(images)
        imagePath = fullfile(repoRoot, images.image_path(j));
        if ~isfile(imagePath)
            error('calibrateGLCM:MissingImage', 'Normal development image is missing: %s', images.image_path(j));
        end
        % Use exactly the same preprocessing as detection.
        I = preprocessImage(imread(imagePath), cfg);
        imageFeatures{j} = reshape(extractGLCMFeatures(I, cfg), [], 4);
    end
    % Give each window equal weight and divide variance by the total window count.
    values = vertcat(imageFeatures{:});
    texture.mean = mean(values, 1);
    texture.std = std(values, 1, 1);
    texture.featureNames = ["contrast","correlation","energy","homogeneity"];
    texture.windowSizePx = cfg.glcm.windowSizePx;
    texture.stridePx = cfg.glcm.stridePx;
    texture.numGrayLevels = cfg.glcm.numGrayLevels;
    texture.offsetsPx = cfg.glcm.offsetsPx;
    texture.referenceImageIds = images.image_id;
    texture.referenceImageCount = height(images);
    texture.windowCount = size(values, 1);
    texture.preprocessing = cfg.preprocessing;
    glcmReference(f).fabricType = fabricTypes(f);
    glcmReference(f).glcm = texture;
    fprintf('Fabric %s: %d normal development images, %d windows.\n', ...
        fabricTypes(f), texture.referenceImageCount, texture.windowCount);
end

% Keep the original full-development reference available for main.
if ~subset
    output = fullfile(repoRoot, 'results', 'calibration');
    if ~isfolder(output)
        mkdir(output);
    end
    filename = fullfile(output, 'glcmReference.mat');
    if ~isfile(filename)
        save(filename, 'glcmReference');
    else
        fprintf('Existing glcmReference.mat preserved.\n');
    end
end
fprintf('GLCM calibration completed in %.3f seconds.\n', toc(elapsed));
end
