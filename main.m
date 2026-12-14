function main(imagePath, method, testPermission)
%MAIN Run and display single-image fabric defect detection from the repository.

repoRoot = fileparts(mfilename('fullpath'));
originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(repoRoot, 'config'), fullfile(repoRoot, 'src'), fullfile(repoRoot, 'experiments'));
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
method = string(method);
if any(method == ["gabor","glcm","improved"])
    if isempty(row)
        error('main:UnknownFabric', 'This method requires a manifest fabric type.');
    end
    calibration = splitGaborDevelopment(manifest,cfg.experiment.randomSeed);
    switch method
        case "gabor"
            cfg.gabor.referenceImageIds = calibration.image_id;
            refs = calibrateGabor(cfg);
        case "glcm"
            cfg.glcm.referenceImageIds = calibration.image_id;
            refs = calibrateGLCM(cfg);
        case "improved"
            refs = calibrateFinalImproved(calibration,repoRoot);
    end
    ref = refs(string({refs.fabricType}) == manifest.fabric_type(row));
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
