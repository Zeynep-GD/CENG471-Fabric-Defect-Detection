function summary = evaluateFinal(varargin)
%EVALUATEFINAL Evaluate the four frozen detectors on one manifest split.
% A confirmed test run reserves its slot before any dataset image is opened.

root = fileparts(fileparts(mfilename('fullpath')));
finalFolder = fullfile(root,'results','final');
parser = inputParser;
parser.FunctionName = mfilename;
parser.PartialMatching = false;
available = ["baseline","gabor","glcm","improved"];
addParameter(parser,'Methods',available,@(x) isstring(x) && isvector(x) && ...
    ~isempty(x) && all(ismember(x,available)) && numel(unique(x))==numel(x));
addParameter(parser,'Split',"dev");
addParameter(parser,'ConfirmTest',false);
addParameter(parser,'MaxImages',Inf);
addParameter(parser,'OutputFolder',"");
addParameter(parser,'SaveDevMasks',false,@(x) islogical(x) && isscalar(x));
parse(parser,varargin{:});
split = parser.Results.Split;
assert(((ischar(split) && isrow(split)) || (isstring(split) && isscalar(split))) && ...
    any(strcmp(split,{'dev','test'})), ...
    'evaluateFinal:InvalidSplit','Split must be "dev" or "test".');
split = string(split);
if split == "test"
    assert(ismember('Methods',parser.UsingDefaults),'Method selection is development only.');
    assert(~parser.Results.SaveDevMasks,'SaveDevMasks is development only.');
    confirm = parser.Results.ConfirmTest;
    assert(islogical(confirm) && isscalar(confirm) && confirm, ...
        'evaluateFinal:TestConfirmationRequired','Test split requires ConfirmTest to be logical true.');
    checkTestSlot(finalFolder);
    assert(ismember('MaxImages',parser.UsingDefaults), ...
        'evaluateFinal:TestMaxImagesForbidden','MaxImages is only allowed for the dev split.');
end
maxImages = parser.Results.MaxImages;
assert(isnumeric(maxImages) && isreal(maxImages) && isscalar(maxImages) && ...
    maxImages >= 1 && maxImages == fix(maxImages), ...
    'evaluateFinal:InvalidMaxImages','MaxImages must be a positive integer or Inf.');
commit = repositoryCommit(root,split == "test");

out = parser.Results.OutputFolder;
if ismember('OutputFolder',parser.UsingDefaults)
    destination = finalFolder;
    if split=="dev", destination = fullfile(root,'results','metrics','dev_eval'); end
    out = fullfile(destination,split + "_" + string(datetime('now','Format','yyyyMMdd_HHmmss')));
end
assert((ischar(out) && isrow(out) && ~isempty(out)) || ...
    (isstring(out) && isscalar(out) && ~ismissing(out) && strlength(out) > 0), ...
    'evaluateFinal:InvalidOutputFolder','OutputFolder must be a nonempty path.');
checkOutputPath(out);
originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(root,'config'),fullfile(root,'src'),fullfile(root,'experiments'));
cfg = defaultConfig();
methods = reshape(parser.Results.Methods,1,[]);

manifestPath = fullfile(root,'dataset','manifest.csv');
opts = detectImportOptions(manifestPath,'Delimiter',',');
opts = setvartype(opts,{'image_id','image_path','mask_path','fabric_type','split'},'string');
opts = setvartype(opts,'is_defective','double');
manifest = readtable(manifestPath,opts);
development = manifest(manifest.split == "dev",:);
[calibration,devEvaluation] = splitGaborDevelopment(development,cfg.experiment.randomSeed);
fabrics = unique(development.fabric_type);
assert(~isempty(fabrics) && all(~ismissing(fabrics)), ...
    'evaluateFinal:InvalidDevelopmentFabrics','The development split must have valid fabric codes.');
for fabric = reshape(fabrics,1,[])
    assert(nnz(calibration.fabric_type == fabric) == 8, ...
        'evaluateFinal:InvalidReferenceCount','Fabric %s must have 8 normal development images.',fabric);
end
evaluation = sortrows(manifest(manifest.split == split,:),'image_id');
assert(~isempty(evaluation),'evaluateFinal:EmptySplit','No manifest rows found for %s.',split);
if split == "dev"
    evaluation = limitEvaluation(sortrows(devEvaluation,'image_id'),parser.Results.MaxImages);
else
    assert(height(evaluation)==97 && nnz(evaluation.is_defective)==41 && ...
        height(calibration)==56 && ~any(ismember(calibration.image_id,evaluation.image_id)), ...
        'evaluateFinal:SplitMismatch','Expected the frozen calibration and 97 test cases.');
    frozen = readtable(fullfile(root,'dataset','calibration_ids.csv'),'Delimiter',',', ...
        'ReadVariableNames',true,'ExpectedNumVariables',6,'TextType','string');
    assert(isequal(sort(calibration.image_id),sort(frozen.image_id)), ...
        'evaluateFinal:CalibrationChanged','Calibration differs from the validated seed-42 IDs.');
    for j = 1:height(evaluation)
        assert(isfile(fullfile(root,evaluation.image_path(j))) && ...
            (~evaluation.is_defective(j) || isfile(fullfile(root,evaluation.mask_path(j)))), ...
            'evaluateFinal:MissingFile','Missing test input for %s.',evaluation.image_id(j));
    end
end

% Calibrate before reserving the final slot. Only development pixels are read here.
referenceSets = cell(1,numel(methods));
calibrationSeconds = zeros(numel(methods),1);
for k = 1:numel(methods)
    timer = tic;
    referenceSets{k} = selectedReferences(methods(k),calibration,root,false);
    calibrationSeconds(k,1) = toc(timer);
end
if split == "test"
    reserveTestOutput(finalFolder,out);
else
    createFolder(out);
end
exampleFolder = fullfile(out,'examples');
createFolder(exampleFolder);

names = {'image_id','fabric_type','is_defective','method','gtPx','roiExcludedGtPx','predictedPx', ...
    'componentCount','TP','FP','FN','TN','precision','recall','f1','iou', ...
    'runtimeSec','imageDetected','overlapsGT','gtRegions','gtRegionsHit','note'};
types = [{'string','string','logical','string'},repmat({'double'},1,13), ...
    {'logical','logical','double','double','string'}];
pairCount = height(evaluation) * numel(methods);
perImage = table('Size',[pairCount numel(names)],'VariableTypes',types,'VariableNames',names);
errors = table('Size',[0 5],'VariableTypes',repmat({'string'},1,5), ...
    'VariableNames',{'image_id','fabric_type','method','identifier','message'});
thresholds = table();
writetable(table(methods',calibrationSeconds,'VariableNames',{'method','seconds'}), ...
    fullfile(out,'calibration_times.csv'));
index = 0;
for method = methods
    refs = referenceSets{methods == method};
    quantile = NaN;
    if method=="improved", quantile = cfg.improved.quantile; end
    for item = reshape(refs,1,[])
        entry = table(method,item.fabricType,item.version,quantile,double(item.threshold), ...
            'VariableNames',{'method','fabric_type','version','quantile','threshold'});
        thresholds = [thresholds;entry]; %#ok<AGROW>
    end
    if method=="improved"
        save(fullfile(out,'improved_references.mat'),'refs');
    end
    exampleIndices = zeros(0,1);
    overlays = cell(0,1);
    for j = 1:height(evaluation)
        row = evaluation(j,:);
        index = index + 1;
        identity = {row.image_id,row.fabric_type,logical(row.is_defective),method};
        try
            ref = refs([refs.fabricType]==row.fabric_type);
            cfg.general.fabricType = row.fabric_type;
            [scores,raw,pred,gt,roi] = scoreImage(root,row,method,cfg,ref);
            if parser.Results.SaveDevMasks
                save(fullfile(out,method+"_"+row.image_id+".mat"),'pred','roi');
            end
            perImage(index,:) = [identity,scores,{""}];
            [best,worst,normal] = rankExamples(perImage,[exampleIndices; index]);
            keep = unique([best; worst; normal]);
            if any(keep == index)
                overlay = makeOverlay(raw,pred,gt);
                [~,positions] = ismember(keep,[exampleIndices; index]);
                candidates = [overlays; {overlay}];
                exampleIndices = keep;
                overlays = candidates(positions);
            end
        catch exception
            errors(end + 1,:) = errorRecord(row,method,exception); %#ok<AGROW>
            perImage(index,:) = [identity,failureScores(root,row), ...
                {"error: " + string(exception.message)}];
        end
    end
    [best,worst,normal] = rankExamples(perImage,exampleIndices);
    selections = {best,worst,normal};
    labels = ["best","worst","normal"];
    for i = 1:numel(exampleIndices)
        selected = exampleIndices(i);
        row = perImage(selected,:);
        try
            for category = 1:numel(labels)
                rank = find(selections{category} == selected,1);
                if ~isempty(rank)
                    filename = sprintf('%s_%s_%d_%s.png',method,labels(category),rank,row.image_id);
                    imwrite(overlays{i},fullfile(exampleFolder,filename));
                end
            end
        catch exception
            errors(end + 1,:) = errorRecord(row,method,exception); %#ok<AGROW>
            perImage.note(selected) = "example error: " + string(exception.message);
        end
    end
end

[summary,byFabric] = summarizeResults(perImage,evaluation,methods);
writetable(perImage,fullfile(out,'per_image.csv'));
if ~isempty(errors)
    writetable(errors,fullfile(out,'errors.csv'));
end
writetable(summary,fullfile(out,'summary.csv'));
writetable(byFabric,fullfile(out,'summary_by_fabric.csv'));
writetable(thresholds,fullfile(out,'references_thresholds.csv'));
cfg.general = rmfield(cfg.general,'fabricType');
writeProtocol(out,split,cfg,commit,calibration,evaluation,methods,height(errors));

fprintf('Final %s evaluation: %d image-method pairs, %d errors.\n',split,pairCount,height(errors));
disp(summary(summary.excluded == "",{'method','imageCount','errorCount','microF1','microIoU', ...
    'macroF1','macroIoU','normalFalsePositivePixelPercent','regionRecall','meanRuntimeSec', ...
    'roiExcludedGtPx'}));
end

function checkTestSlot(finalFolder)
%CHECKTESTSLOT Reject another test run even with a custom output path.

entries = dir(fullfile(finalFolder,'test_*'));
assert(~any([entries.isdir]),'evaluateFinal:TestRunExists', ...
    'A test run already exists under %s.',finalFolder);
end

function commit = repositoryCommit(root,isTest)
%REPOSITORYCOMMIT Check tracked changes and record the full commit without Git writes.

originalFolder = pwd;
restoreFolder = onCleanup(@() cd(originalFolder));
cd(root);
if isTest
    [status,output] = system(['git --no-optional-locks status --porcelain --untracked-files=normal ' ...
        '-- src config experiments dataset/manifest.csv dataset/calibration_ids.csv']);
    assert(status == 0,'evaluateFinal:GitUnavailable','Could not check Git status: %s',strtrim(output));
    assert(isempty(strtrim(output)),'evaluateFinal:DirtyTrackedFiles', ...
        'Tracked changes under src, config, or experiments block test evaluation:\n%s',strtrim(output));
end
[status,output] = system('git --no-optional-locks rev-parse --verify HEAD');
commit = 'unavailable';
if status == 0 && ~isempty(strtrim(output))
    commit = strtrim(output);
elseif isTest
    error('evaluateFinal:GitUnavailable','Could not read the Git commit: %s',strtrim(output));
end
end

function checkOutputPath(out)
assert(~isfolder(out) && ~isfile(out),'evaluateFinal:OutputFolderExists', ...
    'Output path already exists: %s',out);
end

function createFolder(folder)
[created,message,messageId] = mkdir(folder);
if strcmp(messageId,'MATLAB:MKDIR:DirectoryExists')
    error('evaluateFinal:OutputFolderExists','Output path already exists: %s',folder);
end
assert(created,'evaluateFinal:CreateOutputFolder','Could not create %s: %s',folder,message);
end

function reserveTestOutput(finalFolder,out)
%RESERVETESTOUTPUT Serialize the check and creation of a permanent run marker.

[created,message] = mkdir(finalFolder);
assert(created,'evaluateFinal:CreateOutputFolder','Could not create %s: %s',finalFolder,message);
lock = fullfile(finalFolder,'.test_reservation');
lockDir = java.io.File(char(lock));
assert(lockDir.mkdir(),'evaluateFinal:TestRunInProgress','A test run is being reserved in %s.',finalFolder);
releaseLock = onCleanup(@() rmdir(lock));
checkTestSlot(finalFolder);
checkOutputPath(out);
createFolder(out);
entries = dir(fullfile(finalFolder,'test_*'));
if ~any([entries.isdir])
    createFolder(fullfile(finalFolder,'test_custom_' + string(datetime('now','Format','yyyyMMdd_HHmmss'))));
end
end

function rows = limitEvaluation(rows,maxImages)
%LIMITEVALUATION Keep the sorted prefix with class coverage when possible.

count = min(height(rows),maxImages);
indices = (1:count)';
if count >= 2 && count < height(rows)
    defective = logical(rows.is_defective);
    opposite = find(defective ~= defective(1),1);
    if ~isempty(opposite) && opposite > count
        indices(end) = opposite;
    end
end
rows = rows(indices,:);
end

function [scores,raw,pred,gt,roi] = scoreImage(root,row,method,cfg,ref)
%SCOREIMAGE Detect defects before opening the annotation for scoring.

raw = imread(fullfile(root,row.image_path));
result = runDetection(raw,method,cfg,ref);
pred = result.mask;
roi = result.roi;
roiExcludedGtPx = 0;
if row.is_defective
    gt = imread(fullfile(root,row.mask_path));
    roiExcludedGtPx = nnz(gt & ~roi);
else
    gt = false(size(pred));
end
m = evaluateMetrics(pred,gt);
regions = bwconncomp(gt,8);
hits = nnz(cellfun(@(indices) any(pred(indices)),regions.PixelIdxList));
scores = {nnz(gt),roiExcludedGtPx,result.stats.totalAreaPx,result.stats.count,m.TP,m.FP,m.FN,m.TN, ...
    m.precision,m.recall,m.f1,m.iou,result.runtimeSec,result.stats.totalAreaPx > 0, ...
    m.TP > 0,regions.NumObjects,hits};
end

function scores = failureScores(root,row)
%FAILURESCORES Count a failed defect as a miss, using its annotation when available.

scores = {NaN,0,NaN,NaN,NaN,NaN,NaN,NaN,NaN,NaN,NaN,NaN,NaN,false,false,NaN,NaN};
if row.is_defective
    scores(11:12) = {0,0};
    try
        gt = imread(fullfile(root,row.mask_path));
        m = evaluateMetrics(false(size(gt)),gt);
        regions = bwconncomp(gt,8);
        scores = {nnz(gt),0,0,0,m.TP,m.FP,m.FN,m.TN,m.precision,m.recall,0,0, ...
            NaN,false,false,regions.NumObjects,0};
    catch
        % Without a usable mask only the image-level failure can be measured.
    end
end
end

function record = errorRecord(row,method,exception)
record = {row.image_id,row.fabric_type,method,string(exception.identifier),string(exception.message)};
end

function [best,worst,normal] = rankExamples(rows,indices)
%RANKEXAMPLES Use image IDs to break ties and retain up to three of each group.

defects = indices(rows.is_defective(indices) & ~isnan(rows.f1(indices)));
normals = indices(~rows.is_defective(indices));
best = topExamples(rows,defects,'f1','descend');
worst = topExamples(rows,defects,'f1','ascend');
normal = topExamples(rows,normals,'FP','descend');
end

function indices = topExamples(rows,indices,metric,direction)
% Evaluation indices start in image ID order and sort preserves ties.
values = rows.(metric);
[~,order] = sort(values(indices),direction);
indices = indices(order(1:min(3,numel(order))));
end

function rgb = makeOverlay(raw,pred,gt)
rgb = im2uint8(raw);
if ismatrix(rgb)
    rgb = repmat(rgb,1,1,3);
end
regions = cat(3,pred & ~gt,pred & gt,~pred & gt);
changed = any(regions,3);
for k = 1:3
    channel = rgb(:,:,k);
    colors = regions(:,:,k);
    channel(changed) = uint8(colors(changed)) .* uint8(255);
    rgb(:,:,k) = channel;
end
end

function [summary,byFabric] = summarizeResults(perImage,evaluation,methods)
%SUMMARIZERESULTS Aggregate each method for each applicable annotation treatment.

fabrics = unique(evaluation.fabric_type);
exclusions = "";
if any(evaluation.image_id == "0080_036_01")
    exclusions = ["","0080_036_01"];
end
emptySummary = summarizeGroup(perImage([],:),"","");
summary = emptySummary([],:);
byFabric = addvars(summary,strings(0,1),'After','method','NewVariableNames','fabric_type');
for excluded = exclusions
    for method = methods
        rows = perImage(perImage.method == method & perImage.image_id ~= excluded,:);
        summary = [summary; summarizeGroup(rows,method,excluded)]; %#ok<AGROW>
        for fabric = reshape(fabrics,1,[])
            group = summarizeGroup(rows(rows.fabric_type == fabric,:),method,excluded);
            group = addvars(group,fabric,'After','method','NewVariableNames','fabric_type');
            byFabric = [byFabric; group]; %#ok<AGROW>
        end
    end
end
end

function group = summarizeGroup(rows,method,excluded)
%SUMMARIZEGROUP Pool pixel counts and include scoring failures in image-level rates.

defective = rows(rows.is_defective,:);
normal = rows(~rows.is_defective,:);
TP = sum(rows.TP,'omitnan');
FP = sum(rows.FP,'omitnan');
FN = sum(rows.FN,'omitnan');
TN = sum(rows.TN,'omitnan');
microPrecision = TP / (TP + FP);
microRecall = TP / (TP + FN);
microF1 = 2*TP / (2*TP + FP + FN);
microIoU = TP / (TP + FP + FN);
macroF1 = mean(defective.f1,'omitnan');
macroIoU = mean(defective.iou,'omitnan');
macroF1Count = nnz(~isnan(defective.f1));
macroIoUCount = nnz(~isnan(defective.iou));
normalFalsePositivePixelPercent = 100 * sum(normal.FP,'omitnan') / sum(normal.FP + normal.TN,'omitnan');
defectiveImageDetectionRate = mean(defective.overlapsGT);
normalImageFalseAlarmRate = mean(normal.imageDetected | startsWith(normal.note,"error: "));
regionRecall = sum(defective.gtRegionsHit,'omitnan') / sum(defective.gtRegions,'omitnan');
meanRuntimeSec = mean(rows.runtimeSec,'omitnan');
plannedImageCount = height(rows);
errorCount = nnz(rows.note ~= "");
imageCount = plannedImageCount - nnz(startsWith(rows.note,"error: "));
defectiveImageCount = height(defective);
normalImageCount = height(normal);
roiExcludedGtPx = sum(rows.roiExcludedGtPx);
iouAtLeast010 = nnz(defective.iou >= 0.10);
iouAtLeast050 = nnz(defective.iou >= 0.50);
areaError = abs(defective.predictedPx - defective.gtPx);
areaMAEPx = mean(areaError,'omitnan');
areaWithin25Count = nnz(areaError <= 0.25 * defective.gtPx);
group = table(method,excluded,plannedImageCount,imageCount,defectiveImageCount, ...
    normalImageCount,errorCount,TP,FP,FN,TN,microPrecision,microRecall,microF1,microIoU, ...
    macroF1,macroIoU,macroF1Count,macroIoUCount,normalFalsePositivePixelPercent, ...
    defectiveImageDetectionRate,normalImageFalseAlarmRate,regionRecall,meanRuntimeSec,roiExcludedGtPx, ...
    iouAtLeast010,iouAtLeast050,areaMAEPx,areaWithin25Count);
% Historical defectiveImageDetectionRate measures contact, not alarm recall.
group.imageTP = nnz(defective.imageDetected);
group.imageFN = height(defective)-group.imageTP;
group.imageFP = nnz(normal.imageDetected | startsWith(normal.note,"error: "));
group.imageTN = height(normal)-group.imageFP;
group.imageAccuracy = (group.imageTP+group.imageTN)/height(rows);
group.imagePrecision = group.imageTP/(group.imageTP+group.imageFP);
group.imageRecall = group.imageTP/height(defective);
group.imageF1 = 2*group.imageTP/(2*group.imageTP+group.imageFP+group.imageFN);
group.balancedAccuracy = (group.imageRecall+group.imageTN/height(normal))/2;
group.gtHitCount = nnz(defective.overlapsGT);
group.gtHitRate = defectiveImageDetectionRate;
group.areaMAPE = mean(areaError./defective.gtPx,'omitnan');
group.jointCount = nnz(areaError<=.25*defective.gtPx & defective.iou>=.5);
end

function writeProtocol(out,split,cfg,commit,calibration,evaluation,methods,errorCount)
%WRITEPROTOCOL Record the frozen settings and the inputs used for the run.

[fid,message] = fopen(fullfile(out,'protocol.txt'),'w');
assert(fid >= 0,'evaluateFinal:ProtocolFile','Could not open protocol.txt: %s',message);
closeProtocol = onCleanup(@() fclose(fid));
fprintf(fid,'MATLAB version: %s\nDate: %s\nGit commit: %s\nSplit: %s\n', ...
    version,char(datetime('now','Format','yyyy-MM-dd HH:mm:ss Z','TimeZone','local')),commit,split);
fprintf(fid,'Methods run: %s\nImage-method errors: %d\n',join(methods,', '),errorCount);
fprintf(fid,['R07-B: selected settings override historical fields. Improved: DualStrict + marginAB.\n' ...
    'Normal references: eight per fabric, seed 42. Full masks are scored.\n']);
fprintf(fid,'Default configuration:\n%s\n',jsonencode(cfg,'PrettyPrint',true));
fprintf(fid,'Calibration IDs by fabric (all four detectors):\n');
for fabric = reshape(unique(calibration.fabric_type),1,[])
    ids = calibration.image_id(calibration.fabric_type == fabric);
    fprintf(fid,'  %s: %s\n',fabric,join(ids,', '));
end
fprintf(fid,'Evaluation image IDs (%d):\n',height(evaluation));
for id = reshape(evaluation.image_id,1,[])
    fprintf(fid,'  %s\n',id);
end
fprintf(fid,['Scoring errors count as missed defects or failed normal decisions in the image rates.\n' ...
    'Failed defects receive zero F1 and IoU. Readable annotations contribute missed pixels and regions.\n' ...
    'Pixel and region totals use available counts. Mean runtime uses scored images.\n' ...
    'Examples are ranked among scored images. Export errors are counted.\n']);
end
