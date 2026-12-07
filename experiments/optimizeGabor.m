function summary = optimizeGabor()
%OPTIMIZEGABOR Run a staged, full-frame comparison on AFID development data.

root = fileparts(fileparts(mfilename('fullpath')));
originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(root,'src'),fullfile(root,'config'),fullfile(root,'experiments'));
manifestPath = fullfile(root,'dataset','manifest.csv');
opts = detectImportOptions(manifestPath,'Delimiter',',');
opts = setvartype(opts,{'image_id','image_path','mask_path','fabric_type','split'},'string');
original = defaultConfig();
[calibration,evaluation] = splitGaborDevelopment(readtable(manifestPath,opts),original.experiment.randomSeed);
out = fullfile(root,'results','metrics','p04_revision');
figureDir = fullfile(root,'results','figures','p04_revision');
mkdirIfMissing(out);
mkdirIfMissing(figureDir);
mkdirIfMissing(fullfile(figureDir,'roi'));
protocol = [calibration;evaluation];
protocol.role = [repmat("calibration",height(calibration),1);repmat("evaluation",height(evaluation),1)];
writetable(protocol(:,{'image_id','fabric_type','is_defective','role'}),fullfile(out,'development_protocol.csv'));

% Declare the screening and recommendation rules before evaluating candidates.
normalFPLimit = 0.02;
roiLossLimit = 0.0025;
minGain = 0.005;
thresholds = [0.5 1 1.5 2 2.5 3 4 5];
original.gabor.referenceImageIds = calibration.image_id;
fullTrial = calibrated("reference","full",original);
roiCfg = original;
roiCfg.gabor.useFabricROI = true;
roiTrial = calibrated("reference","roi",roiCfg);
originalRaw = withoutCleanup(fullTrial);
originalRaw.stage = "original";
originalRaw.label = "original_raw";
originalClean = fullTrial;
originalClean.stage = "original";
originalClean.label = "original_cleaned";

% Screen two reference policies and three aggregations using the raw masks.
baseTrials = [originalRaw originalClean];
for strategy = [fullTrial roiTrial]
    for aggregation = ["rms","max","mean"]
        trial = withoutCleanup(strategy);
        trial.stage = "aggregation_threshold";
        trial.cfg.gabor.scoreAggregation = aggregation;
        baseTrials = [baseTrials thresholdTrials(trial,thresholds)]; %#ok<AGROW>
    end
end
[summary,perImage,roiValidation] = sweep(evaluation,baseTrials,root,figureDir);
archivedPath = fullfile(out,'p04_original_metrics.csv');
if isfile(archivedPath)
    archived = readtable(archivedPath,'Delimiter',',','ReadVariableNames',true,'TextType','string');
    for stage = ["raw","cleaned"]
        if stage == "raw"
            prefix = 'raw';
        else
            prefix = 'clean';
        end
        rows = perImage(perImage.label == "original_" + stage,:);
        assert(isequal(rows.imageID,archived.imageID));
        for field = ["TP","FP","FN","TN"]
            assert(isequal(rows.(field),archived.(prefix + field)), ...
                'Original Gabor no longer matches the pre-revision archive.');
        end
    end
end
writetable(roiValidation,fullfile(out,'roi_validation.csv'));
writetable(compareReferences(fullTrial.refs,roiTrial.refs),fullfile(out,'reference_comparison.csv'));
roiOK = roiAccepted(roiValidation,roiLossLimit);
originalEntry = summary(summary.label == "original_cleaned",:);
screen = summary.stage == "aggregation_threshold";
winner = baseTrials(choose(summary,screen,roiOK,normalFPLimit));
fprintf('Threshold screen winner: %s, %s at %.2f.\n',winner.label, ...
    winner.cfg.gabor.scoreAggregation,winner.cfg.gabor.scoreThreshold);

% Recalibrate each changed preprocessing configuration on the same 56 IDs.
preprocessTrials = winner;
preprocessScores = summary(choose(summary,screen,roiOK,normalFPLimit),:);
preprocessAllowed = true;
coverage = roiValidation(roiValidation.defective,{'imageID','annotationPx','excludedAnnotationPx'});
coverage.Properties.VariableNames{3} = 'excludedSigma08';
for sigma = [0 0.5]
    cfg = winner.cfg;
    cfg.preprocessing.useGaussian = sigma > 0;
    if sigma > 0
        cfg.preprocessing.gaussianSigmaPx = sigma;
    end
    trial = calibrated("gaussian","sigma_" + sigma,cfg);
    candidates = thresholdTrials(trial,thresholds);
    [rows,images,checkedROI] = sweep(evaluation,candidates,root,"");
    summary = [summary;rows]; %#ok<AGROW>
    perImage = [perImage;images]; %#ok<AGROW>
    preprocessScores = [preprocessScores;rows]; %#ok<AGROW>
    preprocessTrials = [preprocessTrials candidates]; %#ok<AGROW>
    preprocessAllowed = [preprocessAllowed;repmat(roiAccepted(checkedROI,roiLossLimit),height(rows),1)]; %#ok<AGROW>
    if cfg.gabor.useFabricROI
        field = 'excludedGaussianOff';
        if sigma > 0
            field = 'excludedSigma05';
        end
        coverage.(field) = checkedROI.excludedAnnotationPx(checkedROI.defective);
    end
end
if width(coverage)>3
    writetable(coverage,fullfile(out,'roi_preprocessing_diagnostic.csv'));
end
winner = preprocessTrials(choose(preprocessScores,preprocessAllowed,roiOK,normalFPLimit));

% Change one cleanup policy at a time after threshold selection.
morphology = [1 2 20;0 0 0;0 1 0;0 1 5;0 2 0];
labels = ["original","disabled","gentle","small_region","closing_only"];
candidates = repmat(winner,1,size(morphology,1));
for k = 1:numel(candidates)
    candidates(k).stage = "morphology";
    candidates(k).label = labels(k);
    candidates(k).cfg.postprocessing = struct('openingRadiusPx',morphology(k,1), ...
        'closingRadiusPx',morphology(k,2),'minRegionAreaPx',morphology(k,3));
end
[rows,images] = sweep(evaluation,candidates,root,"");
summary = [summary;rows];
perImage = [perImage;images];
best = choose(rows,true(height(rows),1),roiOK,normalFPLimit);
winner = candidates(best);
winnerEntry = rows(best,:);

% Try a finer bank only if localization remains weak.
if winnerEntry.macroF1 < 0.12
    cfg = winner.cfg;
    cfg.gabor.wavelengthsPx = [2 4 8];
    fine = calibrated("filter_bank","fine",cfg);
    candidates = thresholdTrials(fine,unique([1.5 2.5 3 4 5 cfg.gabor.scoreThreshold]));
    [rows,images] = sweep(evaluation,candidates,root,"");
    summary = [summary;rows];
    perImage = [perImage;images];
    combined = [winnerEntry;rows];
    candidates = [winner candidates];
    best = choose(combined,true(height(combined),1),roiOK,normalFPLimit);
    winner = candidates(best);
    winnerEntry = combined(best,:);
end

recommended = winnerEntry.normalFPR <= normalFPLimit && ...
    winnerEntry.macroF1 >= originalEntry.macroF1 + minGain && ...
    winnerEntry.macroIoU >= originalEntry.macroIoU && (~winnerEntry.useROI || roiOK);
selected = originalClean;
if recommended
    selected = winner;
end
finalRaw = withoutCleanup(winner);
finalRaw.stage = "comparison";
finalRaw.label = "revised_raw";
winner.stage = "comparison";
winner.label = "revised_cleaned";
[rows,images] = sweep(evaluation,[finalRaw winner],root,"");
summary = [summary;rows];
perImage = [perImage;images];
writetable(summary,fullfile(out,'experiment_summary.csv'));
writetable(perImage,fullfile(out,'per_image_metrics.csv'));
selectedCfg = selected.cfg;
selectedCfg.gabor = rmfield(selectedCfg.gabor,'referenceImageIds');
selectedEntry = winnerEntry;
if ~recommended
    selectedEntry = originalEntry;
end
selectionPolicy = struct('normalFPLimit',normalFPLimit,'roiLossLimit',roiLossLimit,'minGain',minGain);
calibrationIds = calibration.image_id;
evaluationIds = evaluation.image_id;
save(fullfile(out,'selected_configuration.mat'),'selectedCfg','selectedEntry', ...
    'winnerEntry','recommended','selectionPolicy','roiOK','calibrationIds','evaluationIds');
% Preserve the internal validation separation in the exported reference.
gaborReference = selected.refs;
calibrationDir = fullfile(root,'results','calibration');
mkdirIfMissing(calibrationDir);
save(fullfile(calibrationDir,'gaborReference_revised.mat'),'gaborReference','selectedCfg','calibrationIds');
comparisonExamples(root,figureDir,evaluation,images,originalClean,winner);
disp(summary(ismember(summary.label,["original_raw","original_cleaned","revised_raw","revised_cleaned"]), ...
    {'label','macroF1','macroIoU','microF1','microIoU','normalFPR','meanRuntimeSec'}));
end

function trial = calibrated(stage,label,cfg)
timer = tic;
refs = calibrateGabor(cfg);
trial = struct('stage',stage,'label',label,'cfg',cfg,'refs',refs,'calibrationSec',toc(timer));
end

function trial = withoutCleanup(trial)
trial.cfg.postprocessing = struct('openingRadiusPx',0,'closingRadiusPx',0,'minRegionAreaPx',0);
end

function trials = thresholdTrials(trial,thresholds)
trials = repmat(trial,1,numel(thresholds));
for k = 1:numel(thresholds)
    trials(k).cfg.gabor.scoreThreshold = thresholds(k);
end
end

function k = choose(summary,allowed,roiOK,normalFPLimit)
indices = find(allowed & (~summary.useROI | roiOK));
eligible = indices(summary.normalFPR(indices) <= normalFPLimit);
if isempty(eligible)
    % Continue the investigation with the lowest-FP candidate.
    [~,index] = min(summary.normalFPR(indices));
    k = indices(index);
    return;
end
[~,order] = sortrows(summary(eligible,:),{'macroF1','macroIoU','normalFPR'}, ...
    {'descend','descend','ascend'});
k = eligible(order(1));
end

function accepted = roiAccepted(coverage,lossLimit)
accepted = sum(coverage.excludedAnnotationPx) / sum(coverage.annotationPx) <= lossLimit ...
    && ~any(coverage.fullyExcluded);
end

function [summary,perImage,roiValidation] = sweep(rows,trials,root,figureDir)
counts = zeros(height(rows),numel(trials),4);
runtime = zeros(height(rows),numel(trials));
roiStats = zeros(height(rows),5);
edgeCounts = zeros(height(rows),1);
firstByFabric = strings(0,1);
selvageExample = false;
cfg = trials(1).cfg;
needROI = any(arrayfun(@(t) t.cfg.gabor.useFabricROI,trials));
for j = 1:height(rows)
    raw = imread(fullfile(root,rows.image_path(j)));
    timer = tic;
    I = preprocessImage(raw,cfg);
    features = extractGaborFeatures(I,cfg);
    featureSec = toc(timer);
    roi = true(size(I));
    timer = tic;
    if needROI
        roi = detectFabricROI(I,cfg);
    end
    roiSec = toc(timer);
    gt = false(size(I));
    if rows.is_defective(j)
        gt = imread(fullfile(root,rows.mask_path(j)));
    end
    assert(islogical(gt) && isequal(size(gt),size(I)));
    positives = nnz(gt);
    columns = find(any(roi,1));
    band = false(size(roi));
    if columns(1)>1
        band(:,columns(1):min(columns(1)+15,columns(end))) = true;
    end
    if columns(end)<size(roi,2)
        band(:,max(columns(end)-15,columns(1)):columns(end)) = true;
    end
    roiStats(j,:) = [numel(gt) nnz(roi) positives nnz(gt & ~roi) nnz(band)];
    edgeFP = 0;
    cache = cell(2,3);
    scoreSec = zeros(2,3);
    for k = 1:numel(trials)
        run = trials(k).cfg;
        policy = 1 + run.gabor.useFabricROI;
        aggregation = find(["rms","max","mean"] == string(run.gabor.scoreAggregation),1);
        if isempty(cache{policy,aggregation})
            timer = tic;
            ref = trials(k).refs([trials(k).refs.fabricType] == rows.fabric_type(j));
            cache{policy,aggregation} = gaborAnomalyScore(features,ref.gabor,run.gabor.scoreAggregation);
            scoreSec(policy,aggregation) = toc(timer);
        end
        timer = tic;
        mask = cache{policy,aggregation} > run.gabor.scoreThreshold;
        if run.gabor.useFabricROI
            mask = mask & roi;
        end
        mask = postprocessMask(mask,run);
        if run.gabor.useFabricROI
            mask = mask & roi; % Closing can extend beyond the allowed fabric pixels.
        end
        runtime(j,k) = featureSec + scoreSec(policy,aggregation) + toc(timer) + ...
            run.gabor.useFabricROI * roiSec;
        tp = nnz(mask & gt);
        fp = nnz(mask) - tp;
        counts(j,k,:) = [tp fp positives-tp numel(gt)-positives-fp];
        if run.gabor.useFabricROI && aggregation == 1 && run.gabor.scoreThreshold == 3
            edgeFP = nnz(mask & band & ~gt);
        end
    end
    isSelvage = contains(rows.image_id(j),"_022_") && rows.is_defective(j);
    if strlength(figureDir)>0 && (~ismember(rows.fabric_type(j),firstByFabric) || (isSelvage && ~selvageExample))
        selvageExample = selvageExample || isSelvage;
        firstByFabric(end+1) = rows.fabric_type(j); %#ok<AGROW>
        overlay = predictionOverlay(raw,~roi);
        panels = {raw,roi,overlay,~roi,gt};
        headings = {'Original','Fabric ROI','Excluded area overlay','Excluded pixels','Dev annotation'};
        savePanels(fullfile(figureDir,'roi',rows.image_id(j)+".png"),rows.image_id(j),panels,headings,[],[]);
    end
    edgeCounts(j) = edgeFP;
end
roiValidation = table(rows.image_id,rows.fabric_type,logical(rows.is_defective), ...
    100*roiStats(:,2)./roiStats(:,1),100*(roiStats(:,1)-roiStats(:,2))./roiStats(:,1), ...
    roiStats(:,3),roiStats(:,3)-roiStats(:,4),roiStats(:,4), ...
    (roiStats(:,3)-roiStats(:,4))./roiStats(:,3),roiStats(:,4)>0 & roiStats(:,3)==roiStats(:,4), ...
    roiStats(:,5),edgeCounts,'VariableNames',{'imageID','fabricType','defective','roiAreaPercent', ...
    'excludedAreaPercent','annotationPx','retainedAnnotationPx','excludedAnnotationPx', ...
    'annotationCoverage','fullyExcluded','fabricEdgeBandPx','roiRms3EdgeFP'});
[summary,perImage] = formatResults(rows,trials,counts,runtime,roiStats(:,3));
fprintf('%s: %d configurations, %d development images.\n',trials(1).stage,numel(trials),height(rows));
end

function [summary,perImage] = formatResults(rows,trials,counts,runtime,gtCount)
aggregates = cell(numel(trials),1);
details = cell(numel(trials),1);
defective = rows.is_defective == 1;
for k = 1:numel(trials)
    C = reshape(counts(:,k,:),height(rows),4);
    R = ratios(C);
    pooled = sum(C,1);
    micro = ratios(pooled);
    devOnly = R(defective,:);
    macroF1 = mean(devOnly(:,3),'omitnan');
    macroIoU = mean(devOnly(:,4),'omitnan');
    normal = sum(C(~defective,:),1);
    cfg = trials(k).cfg;
    meta = table(trials(k).stage,trials(k).label,cfg.gabor.useFabricROI, ...
        string(cfg.gabor.scoreAggregation),cfg.gabor.scoreThreshold,cfg.preprocessing.useGaussian, ...
        cfg.preprocessing.gaussianSigmaPx,strjoin(string(cfg.gabor.wavelengthsPx),' '), ...
        size(trials(k).refs(1).gabor.filterPairs,1),cfg.postprocessing.openingRadiusPx, ...
        cfg.postprocessing.closingRadiusPx,cfg.postprocessing.minRegionAreaPx, ...
        'VariableNames',{'stage','label','useROI','aggregation','threshold','gaussian','sigma', ...
        'wavelengths','filterCount','openingRadius','closingRadius','minArea'});
    aggregates{k} = [meta table(nnz(defective),nnz(~defective),nnz(~isnan(devOnly(:,3))), ...
        nnz(~isnan(devOnly(:,4))),macroF1,macroIoU,pooled(1),pooled(2),pooled(3),pooled(4), ...
        micro(1),micro(2),micro(3),micro(4),normal(2)/(normal(2)+normal(4)), ...
        mean(runtime(:,k)),trials(k).calibrationSec,'VariableNames',{'defectiveImages','normalImages', ...
        'macroF1Count','macroIoUCount','macroF1','macroIoU','TP','FP','FN','TN','microPrecision', ...
        'microRecall','microF1','microIoU','normalFPR','meanRuntimeSec','calibrationSec'})];
    details{k} = [repmat(meta,height(rows),1) ...
        table(rows.image_id,rows.fabric_type,defective,gtCount,C(:,1)+C(:,2),runtime(:,k), ...
        'VariableNames',{'imageID','fabricType','defective','annotationPx','predictedPx','runtimeSec'}) ...
        array2table([C R],'VariableNames',{'TP','FP','FN','TN','precision','recall','f1','iou'})];
end
summary = vertcat(aggregates{:});
perImage = vertcat(details{:});
end

function R = ratios(C)
tp = C(:,1); fp = C(:,2); fn = C(:,3);
% IEEE 0/0 gives NaN, the same undefined-ratio policy as evaluateMetrics.
R = [tp./(tp+fp) tp./(tp+fn) 2*tp./(2*tp+fp+fn) tp./(tp+fp+fn)];
end

function T = compareReferences(fullRef,roiRef)
rows = cell(numel(fullRef),1);
for k = 1:numel(fullRef)
    a = fullRef(k).gabor;
    b = roiRef(k).gabor;
    n = numel(a.mean);
    rows{k} = table(repmat(fullRef(k).fabricType,n,1),(1:n)', ...
        a.filterPairs(:,1),a.filterPairs(:,2),repmat(a.pixelCount,n,1),repmat(b.pixelCount,n,1), ...
        a.mean',b.mean',a.std',b.std','VariableNames',{'fabricType','channel','wavelengthPx', ...
        'orientationDeg','fullPixels','roiPixels','fullMean','roiMean','fullStd','roiStd'});
end
T = vertcat(rows{:});
end

function comparisonExamples(root,out,rows,details,original,revised)
measured = details(details.label == "revised_cleaned" & details.defective,:);
[~,best] = max(measured.iou);
[~,worst] = min(measured.iou);
normal = rows.image_id(rows.is_defective==0);
ids = unique(["0002_002_00";"0025_019_02";"0073_010_03"; ...
    measured.imageID(best);measured.imageID(worst);normal(1)],'stable');
for id = ids'
    row = rows(rows.image_id==id,:);
    if isempty(row)
        continue;
    end
    raw = imread(fullfile(root,row.image_path));
    I = preprocessImage(raw,revised.cfg);
    refA = original.refs([original.refs.fabricType]==row.fabric_type);
    refB = revised.refs([revised.refs.fabricType]==row.fabric_type);
    [rawA,scoreA] = detectGabor(preprocessImage(raw,original.cfg),original.cfg,refA);
    [rawB,scoreB] = detectGabor(I,revised.cfg,refB);
    roi = detectFabricROI(I,revised.cfg);
    cleanB = postprocessMask(rawB,revised.cfg);
    if revised.cfg.gabor.useFabricROI
        cleanB = cleanB & roi;
    end
    gt = false(size(I));
    if row.is_defective
        gt = imread(fullfile(root,row.mask_path));
    end
    panels = {raw,I,roi,scoreA,scoreB,postprocessMask(rawA,original.cfg),rawB,cleanB,gt, ...
        predictionOverlay(raw,cleanB)};
    headings = {'Original','Revised preprocessing','Candidate fabric ROI','Original score','Revised score', ...
        'Original cleaned','Revised raw','Revised cleaned','Dev annotation','Revised overlay'};
    savePanels(fullfile(out,id+"_comparison.png"),id,panels,headings,[],[]);
    if any(gt(:))
        [yy,xx] = find(gt);
        [~,order] = sort(xx);
        center = order(ceil(numel(order)/2));
        xRange = [max(0.5,xx(center)-65) min(size(I,2)+0.5,xx(center)+65)];
        yRange = [max(0.5,yy(center)-45) min(size(I,1)+0.5,yy(center)+45)];
        savePanels(fullfile(out,id+"_detail.png"),id,panels,headings,xRange,yRange);
    end
end
end

function savePanels(filename,id,panels,headings,xRange,yRange)
fig = figure('Visible','off','Color','white','Position',[20 20 1500 1000]);
cleanup = onCleanup(@() close(fig));
columns = 1;
if ~isempty(xRange)
    columns = 3;
end
layout = tiledlayout(fig,ceil(numel(panels)/columns),columns,'TileSpacing','compact','Padding','compact');
title(layout,id,'Interpreter','none');
scorePanels = numel(panels) == 10;
if scorePanels
    limit = max([max(panels{4},[],'all') max(panels{5},[],'all') eps]);
end
for k = 1:numel(panels)
    ax = nexttile(layout);
    imagesc(ax,panels{k});
    axis(ax,'image','off');
    colormap(ax,gray(256));
    if islogical(panels{k})
        clim(ax,[0 1]);
    elseif isa(panels{k},'uint8')
        clim(ax,[0 255]);
    elseif scorePanels && any(k==[4 5])
        colormap(ax,parula(256));
        clim(ax,[0 limit]);
        colorbar(ax);
    elseif scorePanels && k==2
        clim(ax,[0 1]);
    end
    if ~isempty(xRange)
        xlim(ax,xRange);
        ylim(ax,yRange);
    end
    title(ax,headings{k});
end
exportgraphics(layout,filename,'Resolution',110);
end

function overlay = predictionOverlay(raw,mask)
overlay = repmat(raw,1,1,3);
r = overlay(:,:,1);
g = overlay(:,:,2);
g(mask) = uint8(0.55*double(g(mask)));
r(mask) = uint8(0.55*double(r(mask))+0.45*255);
overlay(:,:,1) = r;
overlay(:,:,2) = g;
overlay(:,:,3) = g;
end

function mkdirIfMissing(path)
if ~isfolder(path)
    mkdir(path);
end
end
