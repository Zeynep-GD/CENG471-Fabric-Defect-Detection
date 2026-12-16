function summary = evaluateDev(varargin)
%EVALUATEDEV Score detector configurations on held-out development rows.
% Selected production evaluation is the default. Use 'Legacy',true for historical studies.
if numel(varargin)<2 || ~strcmpi(varargin{1},'Legacy') || ~isequal(varargin{2},true)
    assert(~any(strcmpi(varargin(1:2:end),'Split')),'Only development evaluation is permitted.');
    summary = evaluateFinal('Split',"dev",varargin{:});
    return
end
varargin = varargin(3:end);
% Methods selects detectors, MaxImages caps evaluation, and OutputFolder sets the run directory.
% UseROI enables the common fabric ROI for baseline, Gabor and GLCM.
% ThresholdQuantile calibrates these detectors on each fabric's normal reference images.

root = fileparts(fileparts(mfilename('fullpath')));
supported = ["baseline","gabor","gabor_revised","glcm","improved"];
defaultFolder = fullfile(root,'results','metrics','dev_eval', ...
    'run_' + string(datetime('now','Format','yyyyMMdd_HHmmss')));
parser = inputParser;
parser.FunctionName = mfilename;
parser.PartialMatching = false;
addParameter(parser,'Methods',supported,@(x) isstring(x) && isvector(x) && ...
    ~isempty(x) && all(ismember(x,supported)) && numel(unique(x)) == numel(x));
addParameter(parser,'MaxImages',Inf,@(x) isnumeric(x) && isreal(x) && ...
    isscalar(x) && x >= 1 && x == fix(x));
addParameter(parser,'UseROI',false,@(x) islogical(x) && isscalar(x));
addParameter(parser,'ThresholdQuantile',[],@(x) isequal(x,[]) || ...
    (isnumeric(x) && isreal(x) && isscalar(x) && x > 0 && x < 1));
addParameter(parser,'OutputFolder',defaultFolder,@(x) ...
    (ischar(x) && isrow(x) && ~isempty(x)) || ...
    (isstring(x) && isscalar(x) && ~ismissing(x) && strlength(x) > 0));
parse(parser,varargin{:});
methods = reshape(parser.Results.Methods,1,[]);
quantile = parser.Results.ThresholdQuantile;
out = parser.Results.OutputFolder;
if isfolder(out) || isfile(out)
    error('evaluateDev:OutputFolderExists','Output path already exists: %s',out);
end

originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(root,'config'),fullfile(root,'src'),fullfile(root,'experiments'));
cfg = defaultConfig();
cfg.general.legacy = true;
useROI = parser.Results.UseROI;
if useROI
    cfg.general.useFabricROI = true;
end
manifestPath = fullfile(root,'dataset','manifest.csv');
opts = detectImportOptions(manifestPath,'Delimiter',',');
opts = setvartype(opts,{'image_id','image_path','mask_path','fabric_type','split'},'string');
opts = setvartype(opts,'is_defective','double');
manifest = readtable(manifestPath,opts);
manifest = manifest(manifest.split == "dev",:);
[calibration,evaluation] = splitGaborDevelopment(manifest,cfg.experiment.randomSeed);
assert(all(calibration.split == "dev") && all(evaluation.split == "dev"), ...
    'evaluateDev:TestSplitForbidden','Only development rows may be used.');
evaluation = limitEvaluation(sortrows(evaluation,'image_id'),parser.Results.MaxImages);

[created,message,messageId] = mkdir(out);
if strcmp(messageId,'MATLAB:MKDIR:DirectoryExists')
    error('evaluateDev:OutputFolderExists','Output path already exists: %s',out);
end
assert(created,'evaluateDev:CreateOutputFolder','Could not create %s: %s',out,message);

revisedPath = fullfile(root,'results','calibration','gaborReference_revised.mat');
skipped = strings(1,0);
if any(methods == "gabor_revised") && ~isfile(revisedPath)
    warning('evaluateDev:MissingRevisedReference', ...
        'Skipping gabor_revised because %s is missing.',revisedPath);
    skipped = "gabor_revised";
    methods(methods == skipped) = [];
end

pairCount = height(evaluation) * numel(methods);
names = {'image_id','fabric_type','is_defective','method','gtPx','roiExcludedGtPx','predictedPx', ...
    'componentCount','TP','FP','FN','TN','precision','recall','f1','iou', ...
    'runtimeSec','imageDetected','overlapsGT','gtRegions','gtRegionsHit','note'};
types = [{'string','string','logical','string'},repmat({'double'},1,13), ...
    {'logical','logical','double','double','string'}];
perImage = table('Size',[pairCount numel(names)],'VariableTypes',types,'VariableNames',names);
errors = table('Size',[pairCount 5],'VariableTypes',repmat({'string'},1,5), ...
    'VariableNames',{'image_id','fabric_type','method','identifier','message'});
scoredCount = 0;
errorCount = 0;
if ~isempty(quantile)
    fabrics = unique(calibration.fabric_type);
    [~,fabricIndices] = ismember(evaluation.fabric_type,fabrics);
    thresholds = table('Size',[0 4],'VariableTypes',{'string','string','double','double'}, ...
        'VariableNames',{'method','fabric_type','quantile','threshold'});
end
for method = methods
    calibrate = ~isempty(quantile) && ~any(method == ["gabor_revised","improved"]);
    setupError = [];
    try
        [detector,cfgMethod,refs] = methodSetup(method,cfg,calibration,revisedPath);
    catch exception
        if calibrate
            rethrow(exception);
        end
        setupError = exception;
    end
    if calibrate
        fabricCfgs = cell(numel(fabrics),1);
        thresholdField = 'scoreThreshold';
        if method == "baseline"
            thresholdField = 'residualThreshold';
        end
        for f = 1:numel(fabrics)
            fabric = fabrics(f);
            paths = fullfile(root,calibration.image_path(calibration.fabric_type == fabric));
            ref = fabricReference(method,refs,fabric,calibration);
            threshold = calibrateThreshold(method,cfgMethod,ref,paths,quantile);
            cfgFabric = cfgMethod;
            cfgFabric.(char(method)).(thresholdField) = threshold;
            fabricCfgs{f} = cfgFabric;
            thresholds(end + 1,:) = {method,fabric,double(quantile),threshold}; %#ok<AGROW>
        end
    end
    for j = 1:height(evaluation)
        row = evaluation(j,:);
        try
            if ~isempty(setupError)
                rethrow(setupError);
            end
            ref = fabricReference(method,refs,row.fabric_type,calibration);
            cfgImage = cfgMethod;
            if calibrate
                cfgImage = fabricCfgs{fabricIndices(j)};
            end
            scores = scoreImage(root,row,detector,cfgImage,ref);
            perImage(scoredCount + 1,:) = [ ...
                {row.image_id,row.fabric_type,logical(row.is_defective),method},scores,{""}];
            scoredCount = scoredCount + 1;
        catch exception
            errorCount = errorCount + 1;
            errors(errorCount,:) = {row.image_id,row.fabric_type,method, ...
                string(exception.identifier),string(exception.message)};
        end
    end
end
perImage = perImage(1:scoredCount,:);
errors = errors(1:errorCount,:);

[summary,byFabric] = summarizeResults(perImage,evaluation,methods);
writetable(perImage,fullfile(out,'per_image.csv'));
if errorCount > 0
    writetable(errors,fullfile(out,'errors.csv'));
end
writetable(summary,fullfile(out,'summary.csv'));
writetable(byFabric,fullfile(out,'summary_by_fabric.csv'));
if ~isempty(quantile)
    writetable(thresholds,fullfile(out,'thresholds.csv'));
end
writeProtocol(root,out,calibration,evaluation,methods,skipped,errorCount,useROI,quantile);

fprintf('Development evaluation: %d scored image-method pairs, %d errors.\n',scoredCount,errorCount);
disp(summary(summary.excluded == "",{'method','imageCount','errorCount','microF1','microIoU', ...
    'macroF1','macroIoU','normalFalsePositivePixelPercent','regionRecall','meanRuntimeSec', ...
    'roiExcludedGtPx'}));
end

function rows = limitEvaluation(rows,maxImages)
%LIMITEVALUATION Keep a sorted prefix, swapping its last row for class coverage if needed.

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

function [detector,cfg,refs] = methodSetup(method,cfg,calibration,revisedPath)
%METHODSETUP Prepare the detector configuration and its reference array.

detector = method;
refs = [];
calibrationIds = calibration.image_id;
switch method
    case "gabor"
        if isfield(cfg.general,'useFabricROI') && cfg.general.useFabricROI
            cfg.gabor.useFabricROI = true;
        end
        cfg.gabor.referenceImageIds = calibrationIds;
        refs = calibrateGabor(cfg);
    case "gabor_revised"
        saved = load(revisedPath,'selectedCfg','gaborReference');
        detector = "gabor";
        cfg = saved.selectedCfg;
        cfg.general.legacy = true;
        refs = saved.gaborReference;
    case "glcm"
        cfg.glcm.referenceImageIds = calibrationIds;
        refs = calibrateGLCM(cfg);
    case "improved"
        root = fileparts(fileparts(mfilename('fullpath')));
        refs = calibrateFinalImproved(calibration,root);
end
end

function ref = fabricReference(method,refs,fabric,calibration)
%FABRICREFERENCE Select one reference and verify the saved Gabor calibration IDs.

ref = [];
if method == "baseline"
    return;
end
if ~isempty(refs)
    ref = refs(string({refs.fabricType}) == fabric);
end
assert(isscalar(ref),'evaluateDev:InvalidFabricReference', ...
    'Expected one %s reference for fabric %s.',method,fabric);
if method == "gabor_revised"
    expected = calibration.image_id(calibration.fabric_type == fabric);
    actual = string(ref.gabor.referenceImageIds);
    assert(isequal(sort(actual(:)),sort(expected)), ...
        'evaluateDev:RevisedCalibrationMismatch', ...
        'Saved Gabor calibration IDs do not match the development split for fabric %s.',fabric);
end
end

function scores = scoreImage(root,row,detector,cfg,ref)
%SCOREIMAGE Detect defects before opening the annotation for scoring.

raw = imread(fullfile(root,row.image_path));
result = runDetection(raw,detector,cfg,ref);
roiExcludedGtPx = 0;
if row.is_defective
    gt = imread(fullfile(root,row.mask_path));
    if isfield(result,'roi')
        roiExcludedGtPx = nnz(gt & ~result.roi);
    elseif isfield(cfg,'general') && isfield(cfg.general,'useFabricROI') && cfg.general.useFabricROI
        roi = detectFabricROI(result.processed,cfg);
        roiExcludedGtPx = nnz(gt & ~roi);
    end
else
    gt = false(size(raw));
end
m = evaluateMetrics(result.mask,gt);
regions = bwconncomp(gt,8);
hits = nnz(cellfun(@(indices) any(result.mask(indices)),regions.PixelIdxList));
scores = {nnz(gt),roiExcludedGtPx,result.stats.totalAreaPx,result.stats.count,m.TP,m.FP,m.FN,m.TN, ...
    m.precision,m.recall,m.f1,m.iou,result.runtimeSec,result.stats.totalAreaPx > 0, ...
    m.TP > 0,regions.NumObjects,hits};
end

function [summary,byFabric] = summarizeResults(perImage,evaluation,methods)
%SUMMARIZERESULTS Aggregate each method for both annotation treatments and each fabric.

fabrics = unique(evaluation.fabric_type);
exclusions = ["","0080_036_01"];
emptySummary = summarizeGroup(perImage([],:),0,"","");
summary = emptySummary([],:);
byFabric = addvars(summary,strings(0,1),'After','method','NewVariableNames','fabric_type');
for excluded = exclusions
    planned = evaluation(evaluation.image_id ~= excluded,:);
    for method = methods
        scored = perImage(perImage.method == method & perImage.image_id ~= excluded,:);
        summary = [summary; summarizeGroup(scored,height(planned),method,excluded)]; %#ok<AGROW>
        for fabric = reshape(fabrics,1,[])
            group = summarizeGroup(scored(scored.fabric_type == fabric,:), ...
                nnz(planned.fabric_type == fabric),method,excluded);
            group = addvars(group,fabric,'After','method','NewVariableNames','fabric_type');
            byFabric = [byFabric; group]; %#ok<AGROW>
        end
    end
end
end

function group = summarizeGroup(rows,plannedImageCount,method,excluded)
%SUMMARIZEGROUP Compute pooled pixel rates and means over successfully scored rows.

defective = rows(rows.is_defective,:);
normal = rows(~rows.is_defective,:);
TP = sum(rows.TP);
FP = sum(rows.FP);
FN = sum(rows.FN);
TN = sum(rows.TN);
microPrecision = TP / (TP + FP);
microRecall = TP / (TP + FN);
microF1 = 2*TP / (2*TP + FP + FN);
microIoU = TP / (TP + FP + FN);
macroF1 = mean(defective.f1,'omitnan');
macroIoU = mean(defective.iou,'omitnan');
macroF1Count = nnz(~isnan(defective.f1));
macroIoUCount = nnz(~isnan(defective.iou));
normalFalsePositivePixelPercent = 100 * sum(normal.FP) / sum(normal.FP + normal.TN);
defectiveImageDetectionRate = mean(defective.overlapsGT);
normalImageFalseAlarmRate = mean(normal.imageDetected);
regionRecall = sum(defective.gtRegionsHit) / sum(defective.gtRegions);
meanRuntimeSec = mean(rows.runtimeSec);
imageCount = height(rows);
defectiveImageCount = height(defective);
normalImageCount = height(normal);
errorCount = plannedImageCount - imageCount;
roiExcludedGtPx = sum(rows.roiExcludedGtPx);
group = table(method,excluded,plannedImageCount,imageCount,defectiveImageCount, ...
    normalImageCount,errorCount,TP,FP,FN,TN,microPrecision,microRecall,microF1,microIoU, ...
    macroF1,macroIoU,macroF1Count,macroIoUCount,normalFalsePositivePixelPercent, ...
    defectiveImageDetectionRate,normalImageFalseAlarmRate,regionRecall,meanRuntimeSec,roiExcludedGtPx);
end

function writeProtocol(root,out,calibration,evaluation,methods,skipped,errorCount,useROI,quantile)
%WRITEPROTOCOL Record the inputs and environment for this development run.

[fid,message] = fopen(fullfile(out,'protocol.txt'),'w');
assert(fid >= 0,'evaluateDev:ProtocolFile','Could not open protocol.txt: %s',message);
closeProtocol = onCleanup(@() fclose(fid));
fprintf(fid,'Development data only. Held-out test split not used.\n');
roiStatus = 'off';
if useROI
    roiStatus = 'on';
end
fprintf(fid,'Common fabric ROI: %s\n',roiStatus);
if ~isempty(quantile)
    fprintf(fid,'Threshold quantile: %.16g\n',quantile);
end
fprintf(fid,'MATLAB version: %s\nDate: %s\nGit short commit: %s\n', ...
    version,char(datetime('now')),gitCommit(root));
fprintf(fid,'Methods run: %s\nMethods skipped: %s\nImage-method errors: %d\n', ...
    joinList(methods),joinList(skipped),errorCount);
fprintf(fid,'Evaluation image IDs (%d):\n',height(evaluation));
for id = reshape(evaluation.image_id,1,[])
    fprintf(fid,'  %s\n',id);
end
fprintf(fid,'Calibration IDs by fabric:\n');
for fabric = reshape(unique(calibration.fabric_type),1,[])
    ids = calibration.image_id(calibration.fabric_type == fabric);
    fprintf(fid,'  %s: %s\n',fabric,join(ids,', '));
end
end

function text = joinList(values)
%JOINLIST Format the protocol's method lists, including empty lists.

text = 'none';
if ~isempty(values)
    text = char(join(values,', '));
end
end

function commit = gitCommit(root)
%GITCOMMIT Read the repository commit when Git is available.

commit = 'unavailable';
originalFolder = pwd;
restoreFolder = onCleanup(@() cd(originalFolder));
try
    cd(root);
    [status,output] = system('git rev-parse --short HEAD');
    if status == 0 && ~isempty(strtrim(output))
        commit = strtrim(output);
    end
catch
    % The protocol remains usable without Git metadata.
end
end
