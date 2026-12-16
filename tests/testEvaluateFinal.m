function testEvaluateFinal()
%TESTEVALUATEFINAL Exercise the final evaluator in an isolated synthetic repository.

root = fileparts(fileparts(mfilename('fullpath')));
fixture = tempname;
mkdir(fixture);
originalPath = path;
originalFolder = pwd;
cleanup = onCleanup(@() removeFixture(fixture,originalPath,originalFolder));
makeFixture(root,fixture);
cd(fixture);
addpath(fullfile(fixture,'experiments'));
assert(strcmp(which('evaluateFinal'),fullfile(fixture,'experiments','evaluateFinal.m')));
manifest = readCsv(fullfile(fixture,'dataset','manifest.csv'),{'image_id','fabric_type','split'});
[calibration,~] = splitGaborDevelopment(manifest,42);
normalIds = calibration.image_id;

expectError(@() evaluateFinal('Split',"test"),'evaluateFinal:TestConfirmationRequired');
expectError(@() evaluateFinal('Split',"test",'ConfirmTest',1), ...
    'evaluateFinal:TestConfirmationRequired');
expectError(@() evaluateFinal('Split',"test",'ConfirmTest',true,'MaxImages',3), ...
    'evaluateFinal:TestMaxImagesForbidden');
mkdir(fullfile(fixture,'results','final','test_previous'));
expectError(@() evaluateFinal('Split',"test",'ConfirmTest',true, ...
    'OutputFolder',fullfile(fixture,'custom')), 'evaluateFinal:TestRunExists');

calibration = fullfile(fixture,'results','calibration');
mkdir(calibration);
sentinel = fullfile(calibration,'glcmReference.mat');
marker = pi;
save(sentinel,'marker');
before = calibrationSnapshot(calibration);
assert(size(before,1) == 1 && isfile(sentinel));
out = fullfile(fixture,'dev-output');
summary = evaluateFinal('Split',"dev",'MaxImages',3,'OutputFolder',out);
assert(isequal(before,calibrationSnapshot(calibration)), ...
    'A calibration MAT file was created or modified.');

files = ["per_image.csv","summary.csv","summary_by_fabric.csv", ...
    "references_thresholds.csv","protocol.txt","errors.csv"];
assert(all(isfile(fullfile(out,files))));
methods = ["baseline";"gabor";"glcm";"improved"];
primary = summary(summary.excluded == "",:);
excluded = summary(summary.excluded == "0080_036_01",:);
assert(isequal(primary.method,methods) && isequal(excluded.method,methods));
assert(all(primary.plannedImageCount == 3 & primary.imageCount == 2 & primary.errorCount == 1));
assert(all(primary.defectiveImageCount == 2 & primary.normalImageCount == 1));
assert(all(primary.macroF1Count == 2 & primary.macroIoUCount == 2));
assert(all(primary.defectiveImageDetectionRate == excluded.defectiveImageDetectionRate / 2));
assert(all(excluded.plannedImageCount == 2 & excluded.errorCount == 0));

rows = readCsv(fullfile(out,'per_image.csv'),{'image_id','fabric_type','method','note'});
assert(height(rows) == 12 && all(rows.fabric_type == "00"));
failed = rows(rows.image_id == "0080_036_01",:);
assert(height(failed) == 4 && all(startsWith(failed.note,"error: ")));
assert(all(failed.f1 == 0 & failed.iou == 0));
logged = readCsv(fullfile(out,'errors.csv'),{'image_id','method'});
assert(isequal(logged.method,methods) && all(logged.image_id == "0080_036_01"));
byFabric = readCsv(fullfile(out,'summary_by_fabric.csv'),{'fabric_type','method'});
assert(height(byFabric) == height(summary) && all(byFabric.fabric_type == "00"));
thresholds = readCsv(fullfile(out,'references_thresholds.csv'),{'fabric_type','method'});
assert(isequal(thresholds.method,methods) && all(thresholds.fabric_type=="00" & isfinite(thresholds.threshold)));
thresholds = thresholds(thresholds.method=="improved",:);
assert(isfinite(thresholds.threshold) && thresholds.quantile == 0.9999);

examples = fullfile(out,'examples');
assert(isfolder(examples) && numel(dir(fullfile(examples,'*.png'))) == 12);
overlay = imread(fullfile(examples,'baseline_best_1_0000_001_00.png'));
assert(isequal(size(overlay),[64 128 3]));
protocol = fileread(fullfile(out,'protocol.txt'));
assert(contains(protocol,'Split: dev') && all(contains(protocol,normalIds)));
assert(contains(protocol,'Default configuration:'));
originalVisibility = get(groot,'DefaultFigureVisible');
set(groot,'DefaultFigureVisible','off');
restoreVisibility = onCleanup(@() set(groot,'DefaultFigureVisible',originalVisibility));
initialFigures = findall(groot,'Type','figure');
cliOutput = evalc('main("dataset/0000_001_00.png","improved")');
assert(contains(cliOutput,'Total defect area:'))
delete(setdiff(findall(groot,'Type','figure'),initialFigures))
disp('evaluateFinal checks passed.');
end

function makeFixture(root,fixture)
%MAKEFIXTURE Copy evaluator code and create twelve normal and two defective dev rows.

copyfile(fullfile(root,'config'),fullfile(fixture,'config'));
copyfile(fullfile(root,'src'),fullfile(fixture,'src'));
copyfile(fullfile(root,'main.m'),fixture);
mkdir(fullfile(fixture,'experiments'));
for file = ["evaluateFinal.m","selectedReferences.m","calibrateGabor.m","calibrateGLCM.m","calibrateFinalImproved.m","splitGaborDevelopment.m"]
    copyfile(fullfile(root,'experiments',file),fullfile(fixture,'experiments'));
end
for folder = ["dev14","step1_roi_ablation","step2_postprocessing","step3_detector_improvement","step4_final_refinement"]
    destination = fullfile(fixture,'experiments',folder);
    mkdir(destination);
    copyfile(fullfile(root,'experiments',folder,'*.m'),destination);
end
mkdir(fullfile(fixture,'dataset'));
normalIds = compose('0100_000_%02d',(1:12)');
image_id = ["0000_001_00";"0080_036_01";normalIds];
image_path = "dataset/" + image_id + ".png";
mask_path = ["dataset/defect.png";"dataset/missing.png";strings(12,1)];
fabric_type = repmat("00",14,1);
is_defective = [1;1;zeros(12,1)];
split = repmat("dev",14,1);
[x,y] = meshgrid(1:128,1:64);
gt = false(size(x));
gt(23:34,43:54) = true;
imwrite(gt,fullfile(fixture,mask_path(1)));
for j = 1:numel(image_id)
    raw = uint8(110 + 22*sin(2*pi*x/9 + j/5) + 12*cos(2*pi*y/7));
    if is_defective(j)
        raw(gt) = 245;
    end
    imwrite(raw,fullfile(fixture,image_path(j)));
end
manifest = table(image_id,image_path,mask_path,fabric_type,is_defective,split);
writetable(manifest,fullfile(fixture,'dataset','manifest.csv'));
end

function snapshot = calibrationSnapshot(folder)
%CALIBRATIONSNAPSHOT Compare names, modification times, and bytes for every MAT file.

entries = dir(fullfile(folder,'**','*.mat'));
snapshot = cell(numel(entries),3);
for j = 1:numel(entries)
    file = fullfile(entries(j).folder,entries(j).name);
    fid = fopen(file,'rb');
    assert(fid >= 0);
    closeFile = onCleanup(@() fclose(fid));
    snapshot(j,:) = {file,entries(j).datenum,fread(fid,Inf,'*uint8')};
    clear closeFile
end
end

function rows = readCsv(file,stringColumns)
opts = detectImportOptions(file,'Delimiter',',');
rows = readtable(file,setvartype(opts,stringColumns,'string'));
end

function expectError(action,identifier)
try
    action();
catch exception
    assert(strcmp(exception.identifier,identifier),exception.message);
    return;
end
error('testEvaluateFinal:ExpectedError','Expected %s.',identifier);
end

function removeFixture(fixture,originalPath,originalFolder)
cd(originalFolder);
path(originalPath);
rmdir(fixture,'s');
end
