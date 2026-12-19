function testGabor()
%TESTGABOR Check the filter bank and the development split with synthetic inputs.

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

testSplit(cfg.experiment.randomSeed);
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
disp('Development split checks passed.');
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
