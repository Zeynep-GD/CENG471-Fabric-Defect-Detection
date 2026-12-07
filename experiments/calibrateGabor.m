function gaborReference = calibrateGabor(cfg)
%CALIBRATEGABOR Pool normal development pixels within each fabric type.

elapsed = tic;
repoRoot = fileparts(fileparts(mfilename('fullpath')));
originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(repoRoot,'src'));

manifestPath = fullfile(repoRoot,'dataset','manifest.csv');
if ~isfile(manifestPath)
    error('calibrateGabor:MissingManifest', 'The project dataset/manifest.csv is required.');
end
options = detectImportOptions(manifestPath, 'Delimiter', ',');
options = setvartype(options, {'image_id','image_path','fabric_type','split'}, 'string');
options = setvartype(options, 'is_defective', 'double');
manifest = readtable(manifestPath, options);
development = manifest(manifest.split == "dev", :);
normal = sortrows(development(development.is_defective == 0, :), 'image_id');
subset = isfield(cfg.gabor,'referenceImageIds');
if subset
    ids = string(cfg.gabor.referenceImageIds(:));
    if isempty(ids) || numel(unique(ids)) ~= numel(ids) || ~all(ismember(ids,normal.image_id))
        error('calibrateGabor:InvalidSubset','Reference IDs must be unique normal development IDs.');
    end
    normal = normal(ismember(normal.image_id,ids),:);
end
useROI = false;
if isfield(cfg.gabor,'useFabricROI')
    useROI = cfg.gabor.useFabricROI;
    validateattributes(useROI,{'logical'},{'scalar'},mfilename,'useFabricROI');
end
policy = "full-image";
if useROI
    policy = "edge-plateau-v1";
end
fabricTypes = unique(development.fabric_type);
if isempty(fabricTypes) || any(ismissing(fabricTypes)) || ...
        ~all(ismember(fabricTypes, normal.fabric_type))
    error('calibrateGabor:MissingNormalDevelopment', ...
        'Every development fabric must have at least one labeled normal development image.');
end

wavelengths = reshape(double(cfg.gabor.wavelengthsPx), 1, []);
orientations = reshape(double(cfg.gabor.orientationsDeg), 1, []);
[wavelengthGrid, orientationGrid] = ndgrid(sort(wavelengths), sort(orientations));
filterPairs = [wavelengthGrid(:) orientationGrid(:)];
channelCount = size(filterPairs, 1);
gaborReference = repmat(struct('fabricType',"",'gabor',struct()), numel(fabricTypes), 1);
for f = 1:numel(fabricTypes)
    images = normal(normal.fabric_type == fabricTypes(f), :);
    sums = zeros(1,channelCount);
    sumsSquared = zeros(1,channelCount);
    pixelCount = 0;
    for j = 1:height(images)
        imagePath = fullfile(repoRoot, images.image_path(j));
        if ~isfile(imagePath)
            error('calibrateGabor:MissingImage', 'Normal development image is missing: %s', images.image_path(j));
        end
        I = preprocessImage(imread(imagePath), cfg);
        features = extractGaborFeatures(I, cfg);
        roi = true(size(I));
        if useROI
            roi = detectFabricROI(I,cfg);
        end
        % Accumulate one image at a time. Each channel has the same pixel count.
        for k = 1:channelCount
            channel = features(:,:,k);
            values = channel(roi);
            sums(k) = sums(k) + sum(values);
            sumsSquared(k) = sumsSquared(k) + sum(values.^2);
        end
        pixelCount = pixelCount + nnz(roi);
    end
    texture.mean = sums / pixelCount;
    % Clamp tiny negative variances caused by floating-point rounding.
    texture.std = sqrt(max(sumsSquared / pixelCount - texture.mean.^2, 0));
    if any(~isfinite([texture.mean texture.std]))
        error('calibrateGabor:NonfiniteStatistics','Nonfinite statistics for fabric %s.',fabricTypes(f));
    end
    texture.wavelengthsPx = wavelengths;
    texture.orientationsDeg = orientations;
    texture.filterPairs = filterPairs;
    texture.referenceImageIds = images.image_id;
    texture.referenceImageCount = height(images);
    texture.pixelCount = pixelCount;
    texture.preprocessing = cfg.preprocessing;
    texture.roiPolicy = policy;
    gaborReference(f).fabricType = fabricTypes(f);
    gaborReference(f).gabor = texture;
    fprintf('Fabric %s: %d normal development images, %d pixels per channel.\n', ...
        fabricTypes(f), height(images), pixelCount);
end

if ~subset && ~useROI
    output = fullfile(repoRoot,'results','calibration');
    if ~isfolder(output)
        mkdir(output);
    end
    filename = fullfile(output,'gaborReference.mat');
    if ~isfile(filename)
        save(filename,'gaborReference');
    else
        fprintf('Existing original gaborReference.mat preserved.\n');
    end
end
fprintf('Gabor calibration completed in %.3f seconds.\n', toc(elapsed));
end
