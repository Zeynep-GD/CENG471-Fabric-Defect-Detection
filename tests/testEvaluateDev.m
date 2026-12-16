function testEvaluateDev()
%TESTEVALUATEDEV Check development evaluation in a temporary repository.

root = fileparts(fileparts(mfilename('fullpath')));
originalPath = path;
originalFolder = pwd;
fixture = tempname(root);
mkdir(fixture);
cleanup = onCleanup(@() removeFixture(fixture,originalPath,originalFolder));
manifest = makeFixture(root,fixture);
cd(fixture);
addpath(fullfile(fixture,'experiments'));
assert(strcmp(which('evaluateDev'),fullfile(fixture,'experiments','evaluateDev.m')));

methods = ["baseline","gabor","glcm"];
out = fullfile(fixture,'results','metrics','full');
summary = evaluateDev('Legacy',true,'Methods',methods,'OutputFolder',out);
files = ["per_image.csv","summary.csv","summary_by_fabric.csv","protocol.txt"];
assert(all(isfile(fullfile(out,files))));
assert(~isfile(fullfile(out,'errors.csv')));
assert(~isfile(fullfile(out,'thresholds.csv')));
assert(~isfolder(fullfile(fixture,'results','calibration')));

images = readImageCsv(fullfile(out,'per_image.csv'));
assert(height(images) == 3 * (4 + 3));
assert(all(images.fabric_type == "00"));
assert(isempty(intersect(images.image_id,manifest.image_id(manifest.split == "test"))));
assert(all(images.TP + images.FN == images.gtPx));
assert(all(images.FP + images.TN == 64*128 - images.gtPx));
assert(all(images.TP + images.FP == images.predictedPx));
assert(all(images.gtRegionsHit <= images.gtRegions));
assert(all(images.gtRegions == images.is_defective));
assert(all(images.roiExcludedGtPx == 0));

main = summary(summary.excluded == "",:);
excluded = summary(summary.excluded == "0080_036_01",:);
assert(isequal(main.method,methods') && all(main.imageCount == 7));
assert(all(main.normalImageCount == 4 & main.defectiveImageCount == 3));
assert(all(main.macroF1Count == 3 & main.macroIoUCount == 3));
assert(isequal(excluded.method,methods') && all(excluded.defectiveImageCount == 2));
assert(all(excluded.imageCount == 6));
for j = 1:height(main)
    scored = images(images.method == main.method(j),:);
    assert(height(scored) == 7 && numel(unique(scored.image_id)) == 7);
    assert(main.TP(j) == sum(scored.TP) && main.FP(j) == sum(scored.FP));
    assert(main.FN(j) == sum(scored.FN) && main.TN(j) == sum(scored.TN));
end
fabricPath = fullfile(out,'summary_by_fabric.csv');
opts = detectImportOptions(fabricPath,'Delimiter',',');
byFabric = readtable(fabricPath,setvartype(opts,'fabric_type','string'));
assert(all(byFabric.fabric_type == "00") && height(byFabric) == height(summary));
assert(isequaln(byFabric.microIoU,summary.microIoU) || ...
    all(abs(byFabric.microIoU - summary.microIoU) < 1e-12));

protocol = fileread(fullfile(out,'protocol.txt'));
assert(contains(protocol,'Development data only. Held-out test split not used.'));
assert(contains(protocol,'Common fabric ROI: off'));
assert(~contains(protocol,'Threshold quantile:'));
assert(~any(contains(protocol,manifest.image_id(manifest.split == "test"))));
normalDev = manifest.image_id(manifest.split == "dev" & manifest.is_defective == 0);
calibrationIds = setdiff(normalDev,images.image_id);
assert(numel(calibrationIds) == 8 && contains(protocol,"00: " + join(calibrationIds,', ')));

roiOut = fullfile(fixture,'results','metrics','roi');
roiSummary = evaluateDev('Legacy',true,'Methods',methods,'UseROI',true,'OutputFolder',roiOut);
roiImages = readImageCsv(fullfile(roiOut,'per_image.csv'));
assert(~isfile(fullfile(roiOut,'errors.csv')));
assert(~isfolder(fullfile(fixture,'results','calibration')));
assert(isequal(roiImages.image_id,images.image_id) && isequal(roiImages.gtPx,images.gtPx));
assert(contains(fileread(fullfile(roiOut,'protocol.txt')),'Common fabric ROI: on'));
outside = roiImages.image_id == "0080_036_01";
assert(nnz(outside) == numel(methods));
assert(all(roiImages.roiExcludedGtPx(outside) == 144));
assert(all(roiImages.FN(outside) == 144));
assert(all(roiImages.roiExcludedGtPx(~outside) == 0));
assert(all(roiImages.TP + roiImages.FN == roiImages.gtPx));
assert(all(roiImages.FP + roiImages.TN == 64*128 - roiImages.gtPx));
assert(all(roiSummary.roiExcludedGtPx(roiSummary.excluded == "") == 144));
assert(all(roiSummary.roiExcludedGtPx(roiSummary.excluded ~= "") == 0));

checkThresholdQuantile(fixture);
quantileOut = fullfile(fixture,'quantile');
quantileSummary = evaluateDev('Legacy',true,'Methods',methods,'ThresholdQuantile',0.99, ...
    'UseROI',true,'MaxImages',2,'OutputFolder',quantileOut);
assert(all(quantileSummary.imageCount(quantileSummary.excluded == "") == 2));
assert(~isfile(fullfile(quantileOut,'errors.csv')));
thresholdPath = fullfile(quantileOut,'thresholds.csv');
opts = detectImportOptions(thresholdPath,'Delimiter',',');
thresholds = readtable(thresholdPath,setvartype(opts,{'method','fabric_type'},'string'));
assert(isequal(thresholds.Properties.VariableNames,{'method','fabric_type','quantile','threshold'}));
assert(isequal(thresholds.method,methods') && all(thresholds.fabric_type == "00"));
assert(all(thresholds.quantile == 0.99));
assert(all(isfinite(thresholds.threshold) & thresholds.threshold >= 0));
assert(thresholds.threshold(thresholds.method == "baseline") <= 1);
assert(contains(fileread(fullfile(quantileOut,'protocol.txt')),'Threshold quantile: 0.99'));

warningId = 'evaluateDev:MissingRevisedReference';
warningState = warning('query',warningId);
restoreWarning = onCleanup(@() warning(warningState));
warning('on',warningId);
lastwarn('');
quickOut = fullfile(fixture,'quick');
quick = evaluateDev('Legacy',true,'Methods',["baseline","gabor_revised"],'MaxImages',2,'OutputFolder',quickOut);
[~,lastWarningId] = lastwarn;
assert(strcmp(lastWarningId,warningId) && all(quick.method == "baseline"));
quickImages = readImageCsv(fullfile(quickOut,'per_image.csv'));
fullBaseline = images(images.method == "baseline",:);
firstDefect = find(fullBaseline.is_defective,1);
assert(isequal(quickImages.image_id,fullBaseline.image_id([1 firstDefect])));
assert(height(quickImages) == 2 && nnz(quickImages.is_defective) == 1);
assert(contains(fileread(fullfile(quickOut,'protocol.txt')),'Methods skipped: gabor_revised'));

defectId = quickImages.image_id(quickImages.is_defective == 1);
writeGarbage(fullfile(fixture,manifest.mask_path(manifest.image_id == defectId)));
errorOut = fullfile(fixture,'with_error');
withError = evaluateDev('Legacy',true,'Methods',"baseline",'MaxImages',2,'OutputFolder',errorOut);
logged = readImageCsv(fullfile(errorOut,'errors.csv'));
assert(height(logged) == 1 && logged.image_id == defectId && logged.method == "baseline");
assert(strlength(string(logged.message)) > 0);
assert(withError.errorCount(1) == 1 && withError.imageCount(1) == 1);
assert(isnan(withError.defectiveImageDetectionRate(1)) && isnan(withError.regionRecall(1)));

assertFolderExistsError(out,methods);
checkGLCMCalibration(fixture,manifest,calibrationIds(1));
disp('evaluateDev checks passed.');
end

function manifest = makeFixture(root,fixture)
%MAKEFIXTURE Copy the required code and create one fabric with a complete development split.

copyfile(fullfile(root,'config'),fullfile(fixture,'config'));
copyfile(fullfile(root,'src'),fullfile(fixture,'src'));
mkdir(fullfile(fixture,'experiments'));
for file = ["evaluateDev.m","splitGaborDevelopment.m","calibrateGabor.m","calibrateGLCM.m", ...
        "calibrateThreshold.m"]
    copyfile(fullfile(root,'experiments',file),fullfile(fixture,'experiments'));
end
mkdir(fullfile(fixture,'dataset','ground_truth_binary'));

normalIds = compose('0001_000_%02d',(1:12)');
defectIds = ["0080_036_01";"0081_036_00";"0082_036_00"];
testIds = ["0000_000_00";"0000_001_00"];
image_id = [normalIds;defectIds;testIds];
image_path = "dataset/" + image_id + ".png";
mask_path = strings(17,1);
fabric_type = repmat("00",17,1);
is_defective = [zeros(12,1);ones(3,1);0;1];
split = [repmat("dev",15,1);"test";"test"];
mask_path(is_defective == 1) = "dataset/ground_truth_binary/" + ...
    image_id(is_defective == 1) + ".png";
[x,y] = meshgrid(1:128,1:64);
for j = 1:15
    raw = uint8(110 + 22*sin(2*pi*x/9 + j/5) + 12*cos(2*pi*y/7));
    if is_defective(j)
        gt = false(size(raw));
        cols = 3*j:3*j+11;
        if j == 13
            cols = 4:15; % Annotate a defect entirely within the excluded strip.
        end
        gt(23:34,cols) = true;
        raw(gt) = 245;
        imwrite(gt,fullfile(fixture,mask_path(j)));
    end
    raw(:,1:24) = 255;
    imwrite(raw,fullfile(fixture,image_path(j)));
end
for j = 16:17
    writeGarbage(fullfile(fixture,image_path(j)));
end
writeGarbage(fullfile(fixture,mask_path(17)));
manifest = table(image_id,image_path,mask_path,fabric_type,is_defective,split);
writetable(manifest,fullfile(fixture,'dataset','manifest.csv'));
end

function checkThresholdQuantile(fixture)
%CHECKTHRESHOLDQUANTILE Check the rank of known residuals from two images.

addpath(fullfile(fixture,'src'),fullfile(fixture,'config'));
cfg = defaultConfig();
cfg.preprocessing.useGaussian = false;
cfg.baseline.backgroundWindowSizePx = 3;
paths = fullfile(fixture,["flat.png","impulse.png"]);
imwrite(uint8([0 0 0]),paths(1));
imwrite(uint8([0 255 0]),paths(2));
% The sorted residuals are [0, 0, 0, 1/3, 1/3, 2/3].
assert(calibrateThreshold('baseline',cfg,[],paths,0.55) == double(single(1/3)));
assert(calibrateThreshold('baseline',cfg,[],paths,0.9) == double(single(2/3)));
end

function checkGLCMCalibration(fixture,manifest,normalId)
%CHECKGLCMCALIBRATION Compare pooled windows with an independent ROI check.

addpath(fullfile(fixture,'src'),fullfile(fixture,'config'));
cfg = defaultConfig();
cfg.glcm.referenceImageIds = normalId;
full = calibrateGLCM(cfg);
cfg.general.useFabricROI = true;
inside = calibrateGLCM(cfg);
assert(full.glcm.roiPolicy == "full-image" && inside.glcm.roiPolicy == "edge-plateau-v1");
assert(inside.glcm.windowCount < full.glcm.windowCount);

filename = fullfile(fixture,manifest.image_path(manifest.image_id == normalId));
raw = imread(filename);
I = preprocessImage(raw,cfg);
roi = detectFabricROI(I,cfg);
[features,starts] = extractGLCMFeatures(I,cfg);
accept = arrayfun(@(col) all(roi(:,col:col+cfg.glcm.windowSizePx-1),'all'),starts.colStarts);
expected = reshape(features(:,accept,:),[],4);
assert(inside.glcm.windowCount == size(expected,1) && ~isempty(expected));
assert(isequal(inside.glcm.mean,mean(expected,1)) && isequal(inside.glcm.std,std(expected,1,1)));
assert(~isfolder(fullfile(fixture,'results','calibration')));

% A single full-width window intersects the strip.
imwrite(raw(:,1:64),filename);
cfg.glcm.windowSizePx = 64;
try
    calibrateGLCM(cfg);
catch exception
    assert(strcmp(exception.identifier,'calibrateGLCM:NoROIWindows'),exception.message);
    return;
end
error('testEvaluateDev:ExpectedError','Calibration accepted a fabric with no ROI windows.');
end

function rows = readImageCsv(filename)
%READIMAGECSV Preserve textual IDs and fabric codes when reading scored or failed rows.

opts = detectImportOptions(filename,'Delimiter',',');
opts = setvartype(opts,{'image_id','fabric_type','method'},'string');
if ismember('is_defective',opts.VariableNames)
    opts = setvartype(opts,'is_defective','logical');
end
rows = readtable(filename,opts);
end

function writeGarbage(filename)
%WRITEGARBAGE Create a file that cannot be decoded as an image.

fid = fopen(filename,'w');
assert(fid >= 0);
closeFile = onCleanup(@() fclose(fid));
fprintf(fid,'This file is not an image.\n');
end

function assertFolderExistsError(out,methods)
%ASSERTFOLDEREXISTSERROR Check that an existing output directory is rejected.

try
    evaluateDev('Legacy',true,'Methods',methods,'OutputFolder',out);
catch exception
    assert(strcmp(exception.identifier,'evaluateDev:OutputFolderExists'),exception.message);
    return;
end
error('testEvaluateDev:ExpectedError','The existing output folder was accepted.');
end

function removeFixture(fixture,originalPath,originalFolder)
%REMOVEFIXTURE Restore the MATLAB session and remove the generated repository.

cd(originalFolder);
path(originalPath);
rmdir(fixture,'s');
end
