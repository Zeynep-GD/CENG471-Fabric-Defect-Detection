function main(imagePath, method, testPermission)
%MAIN Run and display single-image fabric defect detection from the repository.

repoRoot = fileparts(mfilename('fullpath'));
originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(repoRoot, 'config'), fullfile(repoRoot, 'src'));
cfg = defaultConfig();
if nargin < 2
    method = cfg.general.defaultMethod;
end

manifestPath = fullfile(repoRoot, 'dataset', 'manifest.csv');
opts = detectImportOptions(manifestPath, 'Delimiter', ',');
opts = setvartype(opts, {'image_id','image_path','mask_path','fabric_type','split'}, 'string');
manifest = readtable(manifestPath, opts);

if nargin == 0
    row = find(manifest.split == "dev" & manifest.is_defective == 1, 1);
    if isempty(row)
        error('main:NoDevelopmentDefect', 'The manifest has no defective development images.');
    end
    imagePath = manifest.image_path(row);
else
    imagePath = relativeImagePath(imagePath);
    manifestPaths = replace(manifest.image_path, "\", "/");
    if ispc
        row = find(strcmpi(manifestPaths, imagePath), 1);
    else
        row = find(manifestPaths == imagePath, 1);
    end
    if ~isempty(row) && manifest.split(row) == "test"
        warning('main:HeldOutTestImage', 'Held-out test images must not be used for development.');
        if nargin < 3 || ~isequal(string(testPermission), "allowTest")
            error('main:TestPermissionRequired', ...
                'Pass ''allowTest'' as the third argument to evaluate a held-out image.');
        end
    end
end

ref = [];
if isequal(method, 'gabor') || isequal(method, "gabor")
    refPath = fullfile(repoRoot, 'results', 'calibration', 'gaborReference.mat');
    if ~isfile(refPath)
        error('main:MissingGaborReference', ['Missing results/calibration/gaborReference.mat. ' ...
            'From the repository root, add config, src, and experiments to the MATLAB path and run ' ...
            'gaborReference = calibrateGabor(defaultConfig()).']);
    end
    if isempty(row)
        error('main:UnknownFabric', 'Gabor detection requires an image with a manifest fabric type.');
    end
    data = load(refPath, 'gaborReference');
    refs = data.gaborReference;
    fabricType = manifest.fabric_type(row);
    index = find(string({refs.fabricType}) == fabricType, 1);
    if isempty(index)
        error('main:FabricReferenceMissing', 'No Gabor reference exists for fabric %s.', fabricType);
    end
    ref = refs(index);
elseif isequal(method, 'glcm') || isequal(method, "glcm")
    refPath = fullfile(repoRoot, 'results', 'calibration', 'glcmReference.mat');
    if ~isfile(refPath)
        error('main:MissingGLCMReference', ['Missing results/calibration/glcmReference.mat. ' ...
            'From the repository root, add config, src, and experiments to the MATLAB path and run ' ...
            'glcmReference = calibrateGLCM(defaultConfig()).']);
    end
    if isempty(row)
        error('main:UnknownFabric', 'GLCM detection requires an image with a manifest fabric type.');
    end
    data = load(refPath, 'glcmReference');
    refs = data.glcmReference;
    fabricType = manifest.fabric_type(row);
    index = find(string({refs.fabricType}) == fabricType, 1);
    if isempty(index)
        error('main:FabricReferenceMissing', 'No GLCM reference exists for fabric %s.', fabricType);
    end
    ref = refs(index);
elseif isequal(method, 'improved') || isequal(method, "improved")
    refPath = fullfile(repoRoot, 'results', 'calibration', 'improvedReference.mat');
    if ~isfile(refPath)
        error('main:MissingImprovedReference', ['Missing results/calibration/improvedReference.mat. ' ...
            'From the repository root, add config, src, and experiments to the MATLAB path and run ' ...
            'improvedReference = calibrateImproved(defaultConfig()).']);
    end
    if isempty(row)
        error('main:UnknownFabric', 'Improved detection requires an image with a manifest fabric type.');
    end
    data = load(refPath, 'improvedReference');
    index = find(string({data.improvedReference.fabricType}) == manifest.fabric_type(row), 1);
    if isempty(index)
        error('main:FabricReferenceMissing', 'No improved reference exists for this fabric.');
    end
    ref = data.improvedReference(index);
end

raw = imread(fullfile(repoRoot, imagePath));
result = runDetection(raw, method, cfg, ref);
fprintf('Runtime: %.6f s\n', result.runtimeSec);
fprintf('Total defect area: %d px (%.3f%%)\n', result.stats.totalAreaPx, result.stats.areaPercent);
fprintf('Component count: %d\n', result.stats.count);

gt = [];
if ~isempty(row) && ~ismissing(manifest.mask_path(row)) && strlength(manifest.mask_path(row)) > 0
    gt = logical(imread(fullfile(repoRoot, manifest.mask_path(row))));
end
visualizeResults(raw, result, gt);
end

function imagePath = relativeImagePath(imagePath)
%RELATIVEIMAGEPATH Normalize a repository-relative path for manifest matching.

if ~((ischar(imagePath) && isrow(imagePath)) || (isstring(imagePath) && isscalar(imagePath)))
    error('main:InvalidImagePath', 'Supply a repository-relative image path as text.');
end
imagePath = replace(string(imagePath), "\", "/");
if ismissing(imagePath) || strlength(imagePath) == 0 || ...
        startsWith(imagePath, "/") || contains(imagePath, ":")
    error('main:InvalidImagePath', 'Supply a repository-relative image path.');
end

parts = split(imagePath, "/");
kept = strings(size(parts));
count = 0;
for index = 1:numel(parts)
    part = parts(index);
    if part == "" || part == "."
        continue;
    end
    if part == ".."
        if count == 0
            error('main:InvalidImagePath', 'The image path must stay inside the repository.');
        end
        count = count - 1;
    else
        count = count + 1;
        kept(count) = part;
    end
end
if count == 0
    error('main:InvalidImagePath', 'Supply a repository-relative image path.');
end
imagePath = join(kept(1:count), "/");
end
