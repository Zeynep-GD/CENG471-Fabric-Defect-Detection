function testGabor()
%TESTGABOR Check features, scoring and calibration with synthetic inputs.

repoRoot = fileparts(fileparts(mfilename('fullpath')));
originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(repoRoot,'src'), fullfile(repoRoot,'config'));
cfg = defaultConfig();

% These vertical stripes vary along x. The wave normal is at 0 degrees.
x = 0:191;
I = repmat(0.5 + 0.4*cos(2*pi*x/8), 128, 1);
features = extractGaborFeatures(I,cfg);
assert(isequal(size(features),[128 192 12]) && isa(features,'double'));
assert(all(isfinite(features(:)) & features(:) >= 0));
rows = 40:89;
cols = 40:153;
assert(mean(features(rows,cols,2),'all') > 5 * mean(features(rows,cols,8),'all'));
constant = extractGaborFeatures(0.5*ones(37,49),cfg);
variation = max(constant,[],[1 2]) - min(constant,[],[1 2]);
assert(all(variation(:) < 1e-10));
assert(isequal(size(extractGaborFeatures(I(:,1:125),cfg)),[128 125 12]));

reordered = cfg;
reordered.gabor.wavelengthsPx = [16 4 8];
reordered.gabor.orientationsDeg = [135 0 90 45];
assert(isequal(features,extractGaborFeatures(I,reordered)));
bad = cfg;
bad.gabor.wavelengthsPx = 1;
assertRejects(@() extractGaborFeatures(I,bad));
bad = cfg;
bad.gabor.orientationsDeg = 361;
assertRejects(@() extractGaborFeatures(I,bad));
bad.gabor.orientationsDeg = [0 0];
assertRejects(@() extractGaborFeatures(I,bad), 'extractGaborFeatures:DuplicateFilters');
assertRejects(@() extractGaborFeatures(single(I),cfg));
assertRejects(@() extractGaborFeatures([NaN 0],cfg));
assertRejects(@() extractGaborFeatures([0 1.1],cfg));
assertRejects(@() extractGaborFeatures(zeros(5,6,3),cfg));
disp('Gabor feature checks passed.');

[w,o] = ndgrid(cfg.gabor.wavelengthsPx,cfg.gabor.orientationsDeg);
regular = reshape(features(rows,cols,:),[],12);
ref = makeReference(cfg, [w(:) o(:)], mean(regular,1), std(regular,1,1));
[~, regularScore] = detectGabor(I,cfg,ref);
disrupted = I;
disrupted(46:84,72:120) = 0.5;
[mask, score] = detectGabor(disrupted,cfg,ref);
assert(islogical(mask) && isequal(size(I),size(mask),size(score)));
assert(all(isfinite(score(:)) & score(:) >= 0));
assert(mean(score(56:74,84:108),'all') > mean(regularScore(56:74,84:108),'all'));

missing = ref;
missing.gabor = rmfield(missing.gabor,'std');
assertRejects(@() detectGabor(I,cfg,missing),'detectGabor:MissingReference');
incompatible = ref;
incompatible.gabor.filterPairs = flipud(ref.gabor.filterPairs);
assertRejects(@() detectGabor(I,cfg,incompatible),'detectGabor:IncompatibleFilters');
incompatible = cfg;
incompatible.preprocessing.gaussianSigmaPx = 1;
assertRejects(@() detectGabor(I,incompatible,ref),'detectGabor:IncompatiblePreprocessing');

% On a zero image the two magnitudes are zero. Z = [1.5 2] by hand.
two = cfg;
two.gabor.wavelengthsPx = [4 8];
two.gabor.orientationsDeg = 0;
zero = zeros(20,32);
pairs = [4 0;8 0];
manual = makeReference(two,pairs,[3 8],[2 4]);
[mask, score] = detectGabor(zero,two,manual);
assert(all(abs(score(:) - sqrt(3.125)) < 1e-12) && ~any(mask(:)));
manual.gabor.mean = [1e-6 2e-6];
manual.gabor.std = [0 1e-12];
two.gabor.scoreThreshold = sqrt(2.5);
[mask, score] = detectGabor(zero,two,manual);
assert(all(abs(score(:) - sqrt(2.5)) < 1e-12) && ~any(mask(:)));
disp('Gabor detector checks passed.');

testCalibration(repoRoot,cfg);
end

function ref = makeReference(cfg,pairs,meanValues,stdValues)
ref.gabor.mean = meanValues;
ref.gabor.std = stdValues;
ref.gabor.wavelengthsPx = cfg.gabor.wavelengthsPx;
ref.gabor.orientationsDeg = cfg.gabor.orientationsDeg;
ref.gabor.filterPairs = pairs;
ref.gabor.preprocessing = cfg.preprocessing;
end

function testCalibration(repoRoot,cfg)
% Use a separate repository layout with two fabrics and unreadable excluded paths.
fixture = tempname;
mkdir(fixture);
originalPath = path;
cleanup = onCleanup(@() removeFixture(fixture,originalPath));
mkdir(fullfile(fixture,'experiments'));
mkdir(fullfile(fixture,'dataset'));
copyfile(fullfile(repoRoot,'experiments','calibrateGabor.m'),fullfile(fixture,'experiments'));
copyfile(fullfile(repoRoot,'src'),fullfile(fixture,'src'));
fixturePath = fullfile(fixture,'experiments');
addpath(fixturePath);

levels = uint8([0 128 200]);
image_id = ["0001_000_00";"0002_000_00";"0001_000_01";"0003_002_00";"0004_000_00"];
image_path = "dataset/" + image_id + ".png";
fabric_type = ["00";"00";"01";"00";"00"];
is_defective = [0;0;0;1;0];
split = ["dev";"dev";"dev";"dev";"test"];
for j = 1:3
    imwrite(repmat(levels(j),[32 48]),fullfile(fixture,image_path(j)));
end
manifest = table(image_id,image_path,fabric_type,is_defective,split);
manifestPath = fullfile(fixture,'dataset','manifest.csv');
writetable(manifest,manifestPath);
cfg.preprocessing.useGaussian = false;
cfg.gabor.wavelengthsPx = 8;
cfg.gabor.orientationsDeg = 0;
first = calibrateGabor(cfg);
assert(isequal([first.fabricType],["00" "01"]));
assert(isequal(first(1).gabor.referenceImageIds,image_id(1:2)));
assert(isequal(first(2).gabor.referenceImageIds,image_id(3)));
assert(first(1).gabor.referenceImageCount == 2 && first(1).gabor.pixelCount == 2*32*48);
assert(first(2).gabor.referenceImageCount == 1 && first(2).gabor.pixelCount == 32*48);
unit = imgaborfilt(ones(32,48),8,0);
% Linearity gives magnitudes a=0 and b=unit*128/255. Equal pixel counts give mean and std b/2.
b = unit(16,24) * 128/255;
assert(abs(first(1).gabor.mean - b/2) < 1e-10 && abs(first(1).gabor.std - b/2) < 1e-10);
assert(abs(first(2).gabor.mean - unit(16,24)*200/255) < 1e-10 && first(2).gabor.std < 1e-7);
assert(isequal(first,calibrateGabor(cfg)));
saved = load(fullfile(fixture,'results','calibration','gaborReference.mat'),'gaborReference');
assert(isequal(saved.gaborReference,first));

manifest.image_path(1) = "dataset/missing.png";
writetable(manifest,manifestPath);
assertRejects(@() calibrateGabor(cfg),'calibrateGabor:MissingImage');
manifest.is_defective(3) = 1;
writetable(manifest,manifestPath);
assertRejects(@() calibrateGabor(cfg),'calibrateGabor:MissingNormalDevelopment');
disp('Gabor calibration fixture passed.');
end

function removeFixture(fixture, originalPath)
path(originalPath);
if ~isfolder(fixture)
    return;
end
previousFolder = pwd;
restoreFolder = onCleanup(@() cd(previousFolder));
cd(tempdir);
tempRoot = pwd;
cd(fixture);
fixtureRoot = pwd;
cd(previousFolder);
if strcmpi(fileparts(fixtureRoot),tempRoot)
    rmdir(fixtureRoot,'s');
end
end

function assertRejects(operation, expectedIdentifier)
try
    operation();
catch exception
    if nargin == 2
        assert(strcmp(exception.identifier,expectedIdentifier),exception.message);
    else
        assert(~isempty(exception.identifier) && ~isempty(exception.message));
    end
    return;
end
error('testGabor:ExpectedError','An invalid input was accepted.');
end
