function testDatasetPreparation()
%TESTDATASETPREPARATION Check the approved path using temporary PNG fixtures.

repoRoot = fileparts(fileparts(mfilename('fullpath')));
fixture = tempname;
mkdir(fixture);
originalPath = path;
cleanup = onCleanup(@() removeFixture(fixture, originalPath));
mkdir(fullfile(fixture, 'experiments'));
mkdir(fullfile(fixture, 'config'));
copyfile(fullfile(repoRoot, 'experiments', 'prepareDataset.m'), fullfile(fixture, 'experiments'));
copyfile(fullfile(repoRoot, 'config', 'defaultConfig.m'), fullfile(fixture, 'config'));
addpath(fullfile(fixture, 'experiments'));
datasetRoot = fullfile(fixture, 'dataset');
mkdir(fullfile(datasetRoot, 'defective'));
mkdir(fullfile(datasetRoot, 'non_defective'));
mkdir(fullfile(datasetRoot, 'ground_truth'));

base = reshape(uint8(1:96), 8, 12);
defective = ["0001_002_04", "0002_006_04", "0044_019_04"];
normal = ["0001_000_04", "0002_000_04", "0003_000_04"];
for i = 1:numel(defective)
    imwrite(base + i, fullfile(datasetRoot, 'defective', defective(i) + ".png"));
    % The first two normal images are identical and must stay in the same split.
    imwrite(base + 10 + max(i,2), fullfile(datasetRoot, 'non_defective', normal(i) + ".png"));
end

annotationFolder = fullfile(datasetRoot, 'ground_truth');
grayMask = zeros(8,12,'uint8');
grayMask(3:4,4:5) = uint8([12 70; 139 250]);
imwrite(grayMask, fullfile(annotationFolder, defective(1) + "_mask.png"));

% Visible positive gray is foreground. Ignore a stored positive value at zero alpha.
alpha = zeros(size(grayMask), 'uint8');
alpha(3,4:5) = uint8([100 255]);
imwrite(grayMask, fullfile(annotationFolder, defective(2) + "_mask.png"), 'Alpha', alpha);

secondMask = zeros(size(grayMask), 'uint8');
secondMask(4:5,5:6) = 40;
imwrite(grayMask, fullfile(annotationFolder, defective(3) + "_mask1.png"));
imwrite(secondMask, fullfile(annotationFolder, defective(3) + "_mask2.png"));

priorRng = rng;
manifest = prepareDataset('approved');
assert(isequal(rng, priorRng));
assert(height(manifest) == 6 && numel(unique(manifest.image_id)) == 6);
assert(isequal(manifest.image_id, sort(manifest.image_id)));
assert(nnz(manifest.split == "dev") == 4 && nnz(manifest.split == "test") == 2);
assert(manifest.split(manifest.image_id == normal(1)) == ...
    manifest.split(manifest.image_id == normal(2)));
assert(any(manifest.split == "dev" & ~manifest.is_defective));
assert(all(manifest.mask_path(~manifest.is_defective) == ""));
assert(all(isfile(fullfile(fixture, manifest.image_path))));

expected = {grayMask > 0, (grayMask > 0) & (alpha > 0), (grayMask > 0) | (secondMask > 0)};
for i = 1:numel(defective)
    maskPath = manifest.mask_path(manifest.image_id == defective(i));
    actual = imread(fullfile(fixture, maskPath));
    assert(islogical(actual) && isequal(actual, expected{i}));
end
manifestPath = fullfile(datasetRoot, 'manifest.csv');
originalCsv = fileread(manifestPath);
assert(isequal(manifest, prepareDataset('approved')));
assert(strcmp(fileread(manifestPath), originalCsv));
options = detectImportOptions(manifestPath);
options = setvartype(options, {'image_id','fabric_type'}, 'string');
imported = readtable(manifestPath, options);
assert(isequal(imported.image_id, manifest.image_id));
assert(all(imported.fabric_type == "04"));

file = fopen(manifestPath, 'a');
assert(file ~= -1);
fprintf(file, 'conflict\n');
fclose(file);
conflictingCsv = fileread(manifestPath);
try
    prepareDataset('approved');
    error('testDatasetPreparation:ExpectedConflict', 'Expected an existing manifest conflict.');
catch exception
    assert(strcmp(exception.identifier, 'prepareDataset:ExistingManifest'), exception.message);
end
assert(strcmp(fileread(manifestPath), conflictingCsv));

% A variable alpha channel on an all-black image is ambiguous.
imwrite(zeros(size(grayMask), 'uint8'), ...
    fullfile(annotationFolder, defective(2) + "_mask.png"), 'Alpha', alpha);
try
    prepareDataset('approved');
    error('testDatasetPreparation:ExpectedAlphaError', 'Expected an ambiguous alpha error.');
catch exception
    assert(strcmp(exception.identifier, 'prepareDataset:ValidationFailed'));
    assert(contains(exception.message, 'Alpha may itself encode the annotation'));
end
assert(strcmp(fileread(manifestPath), conflictingCsv));
disp('Dataset preparation fixture passed.');
end

function removeFixture(fixture, originalPath)
% Check the resolved parent before removing the directory created by this test.
path(originalPath);
[exists, info] = fileattrib(fixture);
[foundTemp, temp] = fileattrib(tempdir);
if exists && foundTemp && strcmpi(fileparts(info.Name), temp.Name)
    rmdir(info.Name, 's');
end
end
