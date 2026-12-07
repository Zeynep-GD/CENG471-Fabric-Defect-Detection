function testGabor()
%TESTGABOR Check features, scoring and calibration with synthetic inputs.

repoRoot = fileparts(fileparts(mfilename('fullpath')));
originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(repoRoot,'src'),fullfile(repoRoot,'config'),fullfile(repoRoot,'experiments'));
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
legacy = two;
legacy.gabor = rmfield(legacy.gabor,{'scoreAggregation','useFabricROI'});
[legacyMask, legacyScore] = detectGabor(zero,legacy,manual);
assert(isequal(legacyMask,mask) && isequal(legacyScore,score));
for k = 1:2
    aggregations = ["max","mean"];
    values = [2,1.75];
    two.gabor.scoreAggregation = aggregations(k);
    two.gabor.scoreThreshold = values(k);
    [mask,score] = detectGabor(zero,two,manual);
    assert(all(score(:) == values(k)) && ~any(mask(:)));
end
bad = two;
bad.gabor.scoreAggregation = 'sum';
assertRejects(@() detectGabor(zero,bad,manual),'detectGabor:InvalidAggregation');
bad = two;
bad.gabor.useFabricROI = true;
assertRejects(@() detectGabor(zero,bad,manual),'detectGabor:IncompatibleROI');
two.gabor.scoreAggregation = 'rms';
manual.gabor.mean = [1e-6 2e-6];
manual.gabor.std = [0 1e-12];
two.gabor.scoreThreshold = sqrt(2.5);
[mask, score] = detectGabor(zero,two,manual);
assert(all(abs(score(:) - sqrt(2.5)) < 1e-12) && ~any(mask(:)));
disp('Gabor detector checks passed.');

testCalibration(repoRoot,cfg);
testSplit(cfg.experiment.randomSeed);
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

% A uniform white strip is excluded from calibration and prediction only in ROI mode.
[x,y] = meshgrid(1:48,1:32);
pixels = uint8(100+30*sin(x+y));
pixels(:,1:12) = 255;
imwrite(pixels,fullfile(fixture,image_path(3)));
roiCfg = cfg;
roiCfg.gabor.useFabricROI = true;
roiCfg.gabor.referenceImageIds = image_id([1 3]);
roiRef = calibrateGabor(roiCfg);
I = preprocessImage(pixels,roiCfg);
roi = detectFabricROI(I,roiCfg);
plane = extractGaborFeatures(I,roiCfg);
assert(nnz(roi) == 32*36);
assert(roiRef(1).gabor.referenceImageCount == 1);
assert(roiRef(2).gabor.pixelCount == nnz(roi));
assert(abs(roiRef(2).gabor.mean - mean(plane(roi))) < 1e-10);
assert(abs(roiRef(2).gabor.std - std(plane(roi),1)) < 1e-10);
assert(isequal(roiRef,calibrateGabor(roiCfg)));
roiCfg.gabor.scoreThreshold = 0;
[mask,score] = detectGabor(I,roiCfg,roiRef(2));
assert(isequal(size(mask),size(I)) && islogical(mask) && all(isfinite(score(:))));
assert(isequal(mask,(score > 0) & roi));
assertRejects(@() detectGabor(I,cfg,roiRef(2)),'detectGabor:IncompatibleROI');
roiCfg.gabor.referenceImageIds = image_id([1 5]);
assertRejects(@() calibrateGabor(roiCfg),'calibrateGabor:InvalidSubset');
after = load(fullfile(fixture,'results','calibration','gaborReference.mat'),'gaborReference');
assert(isequal(after.gaborReference,first));

manifest.image_path(1) = "dataset/missing.png";
writetable(manifest,manifestPath);
assertRejects(@() calibrateGabor(cfg),'calibrateGabor:MissingImage');
manifest.is_defective(3) = 1;
writetable(manifest,manifestPath);
assertRejects(@() calibrateGabor(cfg),'calibrateGabor:MissingNormalDevelopment');
disp('Gabor calibration fixture passed.');
end

function testSplit(seed)
image_id = compose('%02d',(1:14)');
fabric_type = repmat("00",14,1);
is_defective = [zeros(12,1);1;0];
split = [repmat("dev",13,1);"test"];
manifest = table(image_id,fabric_type,is_defective,split);
before = rng;
[calibration,evaluation] = splitGaborDevelopment(manifest,seed);
[again,againEval] = splitGaborDevelopment(flipud(manifest),seed);
assert(isequal(calibration,again) && isequal(evaluation,againEval) && isequal(rng,before));
assert(height(calibration)==8 && height(evaluation)==5);
assert(all(calibration.is_defective==0) && nnz(evaluation.is_defective)==1);
assert(isempty(intersect(calibration.image_id,evaluation.image_id)));
assert(all(evaluation.split=="dev"));
disp('Gabor development split checks passed.');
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
