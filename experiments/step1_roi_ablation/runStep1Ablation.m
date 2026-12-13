function summary = runStep1Ablation(generateFigures)
%RUNSTEP1ABLATION Execute Step 0 verification and Step 1 ROI/Calibration ablation.
% Runs strictly on the verified seed-42 development split (56 normal calibration,
% 91 evaluation: 28 normal + 63 defective). Never accesses held-out test data
% and never modifies any production or existing audit files.
%
% Outputs written to:
%   results/metrics/step1_roi_ablation/*.csv
%   results/calibration/step1_roi_ablation/*.mat
%   results/figures/step1_roi_ablation/*.png

if nargin < 1 || isempty(generateFigures)
    generateFigures = true;
end

scriptDir = fileparts(mfilename('fullpath'));
repoRoot = fileparts(fileparts(scriptDir));

originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(repoRoot, 'config'), ...
    fullfile(repoRoot, 'src'), ...
    fullfile(repoRoot, 'experiments'), ...
    scriptDir);

metricsDir = fullfile(repoRoot, 'results', 'metrics', 'step1_roi_ablation');
calDir = fullfile(repoRoot, 'results', 'calibration', 'step1_roi_ablation');
figDir = fullfile(repoRoot, 'results', 'figures', 'step1_roi_ablation');
for d = {metricsDir, calDir, figDir}
    if ~isfolder(d{1})
        mkdir(d{1});
    end
end

cfg = defaultConfig();
roiCfg = defaultStep1ROIConfig();
regionIoUThreshold = 0.10;

fprintf('=== Step 0 & Step 1: Loading verified seed-42 development split ===\n');
[calibration, evaluation] = loadDevSplitStep1(repoRoot);
nEval = height(evaluation);

% Preload the 91 development evaluation images and canonical masks into RAM
% so timing measurements reflect pure detection + postprocessing without disk I/O.
rawImages = cell(nEval, 1);
gtMasks = cell(nEval, 1);
gtAreas = zeros(nEval, 1);
gtRegionsTotal = 0;
for j = 1:nEval
    rawImages{j} = imread(fullfile(repoRoot, evaluation.image_path(j)));
    if evaluation.is_defective(j) == 1
        gt = logical(imread(fullfile(repoRoot, evaluation.mask_path(j))));
        assert(isequal(size(gt), [size(rawImages{j}, 1), size(rawImages{j}, 2)]), ...
            'runStep1Ablation:MaskSizeMismatch', 'Mask size mismatch for %s.', evaluation.image_id(j));
    else
        gt = false(size(rawImages{j}, 1), size(rawImages{j}, 2));
    end
    gtMasks{j} = gt;
    gtAreas(j) = nnz(gt);
    cc = bwconncomp(gt, 8);
    gtRegionsTotal = gtRegionsTotal + cc.NumObjects;
end
fprintf('Verified dev eval GT: %d defective images, %d GT components, %d GT pixels.\n', ...
    nnz(evaluation.is_defective == 1), gtRegionsTotal, sum(gtAreas));

% -------------------------------------------------------------------------
% Step 0A: Check optional revised Gabor reference distinction (metadata only)
% -------------------------------------------------------------------------
revisedPath = fullfile(repoRoot, 'results', 'calibration', 'gaborReference_revised.mat');
if isfile(revisedPath)
    revData = load(revisedPath, 'selectedCfg');
    if isfield(revData, 'selectedCfg')
        fprintf('Note: Optional gaborReference_revised.mat exists (agg=%s, thr=%.4g, useROI=%d) vs Original Gabor (agg=%s, thr=%.4g, useROI=%d).\n', ...
            string(revData.selectedCfg.gabor.scoreAggregation), revData.selectedCfg.gabor.scoreThreshold, ...
            logical(revData.selectedCfg.gabor.useFabricROI), ...
            string(cfg.gabor.scoreAggregation), cfg.gabor.scoreThreshold, logical(cfg.gabor.useFabricROI));
    end
end

% -------------------------------------------------------------------------
% Step 0B: Reproduce Original Production Methods directly via runDetection()
% -------------------------------------------------------------------------
fprintf('\n=== Step 0: Reproducing original production detectors on dev 56/91 ===\n');
reproRows = cell(6, 1);

% Load archived audit numbers for side-by-side comparison.
auditRef = loadArchivedAuditMetrics(repoRoot);

prodMethods = ["baseline", "gabor", "glcm", "improved"];
for mIdx = 1:numel(prodMethods)
    mName = prodMethods(mIdx);
    cfgProd = cfg;
    tCal = tic;
    switch mName
        case "baseline"
            prodRefs = [];
        case "gabor"
            cfgProd.gabor.referenceImageIds = calibration.image_id;
            prodRefs = calibrateGabor(cfgProd);
        case "glcm"
            cfgProd.glcm.referenceImageIds = calibration.image_id;
            prodRefs = calibrateGLCM(cfgProd);
        case "improved"
            cfgProd.improved.referenceImageIds = calibration.image_id;
            prodRefs = calibrateImproved(cfgProd);
    end
    calSec = toc(tCal);

    tpSum = 0; fpSum = 0; fnSum = 0;
    hit1Px = 0; normAlarm = 0; lostGt = 0;
    for j = 1:nEval
        ref = [];
        if ~isempty(prodRefs)
            ref = prodRefs(string({prodRefs.fabricType}) == evaluation.fabric_type(j));
        end
        res = runDetection(rawImages{j}, char(mName), cfgProd, ref);
        gt = gtMasks{j};
        pm = evaluateMetrics(res.mask, gt);
        tpSum = tpSum + pm.TP;
        fpSum = fpSum + pm.FP;
        fnSum = fnSum + pm.FN;
        if evaluation.is_defective(j) == 1 && pm.TP > 0
            hit1Px = hit1Px + 1;
        end
        if evaluation.is_defective(j) == 0 && res.stats.totalAreaPx > 0
            normAlarm = normAlarm + 1;
        end
        if mName == "improved" && evaluation.is_defective(j) == 1
            v2roi = detectFabricROIv2(res.processed, cfgProd);
            lostGt = lostGt + nnz(gt & ~v2roi);
        end
    end
    microF1 = 2 * tpSum / (2 * tpSum + fpSum + fnSum);
    refRow = auditRef(auditRef.method == mName, :);
    reproRows{mIdx} = table(mName, "production-reproduced", ...
        microF1, hit1Px, normAlarm, tpSum, fpSum, lostGt, calSec, ...
        refRow.reportedF1, refRow.reportedHit, refRow.reportedAlarm, ...
        abs(microF1 - refRow.reportedF1), ...
        'VariableNames', {'method','source','reproducedMicroF1','reproducedHit1Px', ...
        'reproducedNormalAlarms','reproducedTP','reproducedFP','reproducedRoiLostGtPx', ...
        'calibrationRuntimeSec','archivedAuditF1','archivedAuditHit1Px', ...
        'archivedAuditNormalAlarms','absF1Diff'});
    fprintf('  %-10s: F1=%.4f (audit %.4f), Hit=%d/63 (audit %d), Alarm=%d/28 (audit %d), LostGT=%d\n', ...
        mName, microF1, refRow.reportedF1, hit1Px, refRow.reportedHit, normAlarm, refRow.reportedAlarm, lostGt);
end

% Include archived audit-only reference rows for controlROI (ROI A) and Pilot A.
for extraIdx = 1:2
    extraName = ["control_roiA", "pilotA_k2_t1"];
    keyName = ["control", "pilot"];
    refRow = auditRef(auditRef.method == keyName(extraIdx), :);
    reproRows{4 + extraIdx} = table(extraName(extraIdx), "archived-audit-csv", ...
        refRow.reportedF1, refRow.reportedHit, refRow.reportedAlarm, ...
        refRow.reportedTP, refRow.reportedFP, refRow.reportedLostGt, NaN, ...
        refRow.reportedF1, refRow.reportedHit, refRow.reportedAlarm, 0, ...
        'VariableNames', {'method','source','reproducedMicroF1','reproducedHit1Px', ...
        'reproducedNormalAlarms','reproducedTP','reproducedFP','reproducedRoiLostGtPx', ...
        'calibrationRuntimeSec','archivedAuditF1','archivedAuditHit1Px', ...
        'archivedAuditNormalAlarms','absF1Diff'});
end
originalReproTable = vertcat(reproRows{:});
writetable(originalReproTable, fullfile(metricsDir, 'original_reproduction.csv'));

% -------------------------------------------------------------------------
% Step 1A: Standalone ROI Safety Comparison on all 91 dev evaluation images
% -------------------------------------------------------------------------
fprintf('\n=== Step 1A: Measuring Effective ROI Safety across ROI policies ===\n');
roiSafetyTable = evaluateROISafetyPolicies(rawImages, gtMasks, evaluation, cfg, roiCfg);
writetable(roiSafetyTable, fullfile(metricsDir, 'roi_safety.csv'));
disp(roiSafetyTable);

% -------------------------------------------------------------------------
% Step 1B: Calibrate all required Step 1 configurations (56 normal dev only)
% -------------------------------------------------------------------------
fprintf('\n=== Step 1B: Calibrating Step 1 configurations on 56 normal dev images ===\n');
calSpecs = { ...
    'improved', 'original',       'original', 'improved_A'; ...
    'improved', 'edge_connected', 'original', 'improved_B'; ...
    'improved', 'original',       'robust',   'improved_C'; ...
    'improved', 'edge_connected', 'robust',   'improved_D'; ...
    'gabor',    'original',       'original', 'gabor_A'; ...
    'gabor',    'edge_connected', 'original', 'gabor_B'; ...
    'gabor',    'original',       'robust',   'gabor_C'; ...
    'gabor',    'edge_connected', 'robust',   'gabor_D'; ...
    'glcm',     'original',       'original', 'glcm_A'; ...
    'glcm',     'edge_connected', 'original', 'glcm_B'; ...
    'glcm',     'original',       'robust',   'glcm_C'; ...
    'glcm',     'edge_connected', 'robust',   'glcm_D'  ...
    };

refsByConfig = struct();
calRuntimeByConfig = struct();
calStatsAll = cell(size(calSpecs, 1), 1);

for s = 1:size(calSpecs, 1)
    mName = calSpecs{s, 1};
    rMode = calSpecs{s, 2};
    cMode = calSpecs{s, 3};
    tag = calSpecs{s, 4};
    [refs, stTable, cSec] = calibrateStep1(calibration, repoRoot, mName, rMode, cMode, cfg, roiCfg);
    refsByConfig.(tag) = refs;
    calRuntimeByConfig.(tag) = cSec;
    calStatsAll{s} = stTable;
    fprintf('  Calibrated %-12s (%s | ROI=%-14s | Cal=%-8s) in %.2f s\n', ...
        tag, mName, rMode, cMode, cSec);
end
calibrationStatsTable = vertcat(calStatsAll{:});
writetable(calibrationStatsTable, fullfile(metricsDir, 'calibration_statistics.csv'));
save(fullfile(calDir, 'step1_references.mat'), 'refsByConfig', 'calRuntimeByConfig', 'roiCfg', 'cfg');

% -------------------------------------------------------------------------
% Step 1C: Evaluate Configurations A/B/C/D + Baseline + DoG ROI-split controls
% -------------------------------------------------------------------------
fprintf('\n=== Step 1C: Running Controlled Step 1 Ablation on 91 dev images ===\n');
% Columns: {configId, configGroup, method, calRoiMode, detRoiMode, calMode, refTag}
expList = { ...
    'baseline_A_orig',        'A_Original',          'baseline', 'original',       'original',       'none',     ''; ...
    'baseline_B_newROI',      'B_ROI_Only',          'baseline', 'edge_connected', 'edge_connected', 'none',     ''; ...
    'improved_A_orig',        'A_Original',          'improved', 'original',       'original',       'original', 'improved_A'; ...
    'improved_B_newROI',      'B_ROI_Only',          'improved', 'edge_connected', 'edge_connected', 'original', 'improved_B'; ...
    'improved_C_robustCal',   'C_RobustCal_Only',    'improved', 'original',       'original',       'robust',   'improved_C'; ...
    'improved_D_combined',    'D_Combined',          'improved', 'edge_connected', 'edge_connected', 'robust',   'improved_D'; ...
    'improved_Ctrl_calNew',   'Control_CalROI_Only', 'improved', 'edge_connected', 'original',       'original', 'improved_B'; ...
    'improved_Ctrl_detNew',   'Control_DetROI_Only', 'improved', 'original',       'edge_connected', 'original', 'improved_A'; ...
    'gabor_A_orig',           'A_Original',          'gabor',    'original',       'original',       'original', 'gabor_A'; ...
    'gabor_B_newROI',         'B_ROI_Only',          'gabor',    'edge_connected', 'edge_connected', 'original', 'gabor_B'; ...
    'gabor_C_robustCal',      'C_RobustCal_Only',    'gabor',    'original',       'original',       'robust',   'gabor_C'; ...
    'gabor_D_combined',       'D_Combined',          'gabor',    'edge_connected', 'edge_connected', 'robust',   'gabor_D'; ...
    'glcm_A_orig',            'A_Original',          'glcm',     'original',       'original',       'original', 'glcm_A'; ...
    'glcm_B_newROI',          'B_ROI_Only',          'glcm',     'edge_connected', 'edge_connected', 'original', 'glcm_B'; ...
    'glcm_C_robustCal',       'C_RobustCal_Only',    'glcm',     'original',       'original',       'robust',   'glcm_C'; ...
    'glcm_D_combined',        'D_Combined',          'glcm',     'edge_connected', 'edge_connected', 'robust',   'glcm_D'  ...
    };

nExp = size(expList, 1);
perImageBlocks = cell(nExp, 1);
summaryBlocks = cell(nExp, 1);

for eIdx = 1:nExp
    cfgId = string(expList{eIdx, 1});
    cfgGroup = string(expList{eIdx, 2});
    mName = string(expList{eIdx, 3});
    calRoiMode = string(expList{eIdx, 4});
    detRoiMode = string(expList{eIdx, 5});
    calMode = string(expList{eIdx, 6});
    refTag = expList{eIdx, 7};

    if isempty(refTag)
        refs = [];
        calSec = 0;
    else
        refs = refsByConfig.(refTag);
        calSec = calRuntimeByConfig.(refTag);
    end

    rowsCell = cell(nEval, 1);
    for j = 1:nEval
        row = evaluation(j, :);
        fRef = [];
        if ~isempty(refs)
            fRef = refs(string({refs.fabricType}) == row.fabric_type);
        end
        res = runDetectorStep1(rawImages{j}, mName, detRoiMode, cfg, roiCfg, fRef);
        rec = evaluateMetricsStep1(res.mask, res.rawMask, gtMasks{j}, ...
            res.effectiveROI, res.roiInfo.transitionBandMask, row.is_defective == 1, regionIoUThreshold);

        sizeCat = classifyDefectSize(rec.gtPx, row.is_defective == 1);

        rowsCell{j} = table(cfgId, cfgGroup, mName, calRoiMode, detRoiMode, calMode, ...
            row.image_id, row.fabric_type, row.defect_code, logical(row.is_defective == 1), sizeCat, ...
            rec.height, rec.width, res.roiInfo.leftCut, res.roiInfo.rightCut, ...
            rec.roiAreaPct, rec.gtPx, rec.retainedGtPx, rec.excludedGtPx, rec.gtCoveragePct, ...
            rec.gtCompCount, rec.gtCompPartiallyExcluded, rec.gtCompCompletelyErased, ...
            rec.imageAffectedByROI, rec.imageCompletelyErased, ...
            rec.predictedPx, rec.predCompCount, rec.rawTP, rec.rawFP, ...
            rec.TP, rec.FP, rec.FN, rec.TN, rec.precision, rec.recall, rec.f1, rec.iou, ...
            rec.hasOverlap1Px, rec.iouGe001, rec.iouGe010, rec.iouGe050, ...
            rec.legacyRegionsHit1Px, rec.matchedGtRegions1to1, rec.unmatchedPredRegions, ...
            rec.normalAlarm, rec.signedAreaErrorPx, rec.absAreaErrorPx, rec.within25Pct, ...
            rec.fpFirst512Px, rec.fpOutside512Px, rec.fpTransitionBandPx, ...
            rec.fpFirst512RatePct, rec.fpOutside512RatePct, rec.fpTransitionBandRatePct, ...
            res.runtimeSec, ...
            'VariableNames', {'configId','configGroup','method','calRoiMode','detRoiMode','calMode', ...
            'image_id','fabric_type','defect_code','is_defective','defectSizeCategory', ...
            'height','width','leftCutPx','rightCutPx', ...
            'roiAreaPct','gtPx','retainedGtPx','excludedGtPx','gtCoveragePct', ...
            'gtCompCount','gtCompPartiallyExcluded','gtCompCompletelyErased', ...
            'imageAffectedByROI','imageCompletelyErased', ...
            'predictedPx','predCompCount','rawTP','rawFP', ...
            'TP','FP','FN','TN','precision','recall','f1','iou', ...
            'hasOverlap1Px','iouGe001','iouGe010','iouGe050', ...
            'legacyRegionsHit1Px','matchedGtRegions1to1','unmatchedPredRegions', ...
            'normalAlarm','signedAreaErrorPx','absAreaErrorPx','within25Pct', ...
            'fpFirst512Px','fpOutside512Px','fpTransitionBandPx', ...
            'fpFirst512RatePct','fpOutside512RatePct','fpTransitionBandRatePct', ...
            'runtimeSec'});
    end

    tExp = vertcat(rowsCell{:});
    perImageBlocks{eIdx} = tExp;
    summaryBlocks{eIdx} = aggregateMetricsTable(tExp, cfgId, cfgGroup, mName, calRoiMode, detRoiMode, calMode, calSec);

    sRow = summaryBlocks{eIdx};
    fprintf('  %-22s | F1=%.4f IoU=%.4f | Hit1=%.0f IoU10=%.0f IoU50=%.0f | Reg1to1=%.0f/76 | Alarm=%.0f/28 | LostGT=%.0f (Erased=%.0f) | MAE=%.0f\n', ...
        cfgId, sRow.microF1, sRow.microIoU, sRow.hit1PxCount, sRow.iouGe010Count, ...
        sRow.iouGe050Count, sRow.matchedGtRegions1to1, sRow.normalAlarmCount, ...
        sRow.excludedGtPx, sRow.erasedImagesCount, sRow.defectiveAreaMAE);
end

perImageTable = vertcat(perImageBlocks{:});
summary = vertcat(summaryBlocks{:});

writetable(perImageTable, fullfile(metricsDir, 'per_image_metrics.csv'));
writetable(summary, fullfile(metricsDir, 'ablation_summary.csv'));

% -------------------------------------------------------------------------
% Step 1D: Stratified breakdowns (Fabric, Defect Code, Defect Size) & Watchlist
% -------------------------------------------------------------------------
fprintf('\n=== Step 1D: Writing stratified breakdowns and watchlist tables ===\n');
fabricBreakdown = buildStratifiedTable(perImageTable, 'fabric_type');
defectBreakdown = buildStratifiedTable(perImageTable(perImageTable.is_defective, :), 'defect_code');
sizeBreakdown = buildStratifiedTable(perImageTable(perImageTable.is_defective, :), 'defectSizeCategory');

writetable(fabricBreakdown, fullfile(metricsDir, 'fabric_breakdown.csv'));
writetable(defectBreakdown, fullfile(metricsDir, 'defect_breakdown.csv'));
writetable(sizeBreakdown, fullfile(metricsDir, 'defect_size_breakdown.csv'));

namedWatchlist = [ ...
    "0094_027_05"; "0102_010_03"; "0062_022_00"; "0030_019_02"; ...
    "0091_030_01"; "0092_030_01"; "0016_006_02"; "0005_002_01"; ...
    "0002_002_00"; "0013_000_05"; "0002_000_02"];
smallDefIds = evaluation.image_id(evaluation.is_defective == 1 & gtAreas < 20);
watchlistIds = unique([namedWatchlist; smallDefIds], 'stable');
assert(all(ismember(watchlistIds, evaluation.image_id)), ...
    'runStep1Ablation:InvalidWatchlist', 'All watchlist IDs must belong to dev evaluation.');

watchlistTable = perImageTable(ismember(perImageTable.image_id, watchlistIds), :);
watchlistTable = sortrows(watchlistTable, {'image_id', 'method', 'configId'});
writetable(watchlistTable, fullfile(metricsDir, 'watchlist_results.csv'));

% -------------------------------------------------------------------------
% Step 1E: Diagnostic Figures
% -------------------------------------------------------------------------
if generateFigures
    fprintf('\n=== Step 1E: Generating diagnostic figures ===\n');
    figs = generateStep1Figures(repoRoot, evaluation, cfg, roiCfg, refsByConfig, figDir);
    fprintf('Generated %d diagnostic figures in %s.\n', numel(figs), figDir);
end

fprintf('\n=== Step 0 & Step 1 Ablation Complete ===\n');
end

function auditRef = loadArchivedAuditMetrics(repoRoot)
%LOADARCHIVEDAUDITMETRICS Read previously published audit metrics for Step 0 check.

names = ["baseline"; "gabor"; "glcm"; "improved"; "control"; "pilot"];
n = numel(names);
reportedF1 = zeros(n, 1);
reportedHit = zeros(n, 1);
reportedAlarm = zeros(n, 1);
reportedTP = zeros(n, 1);
reportedFP = zeros(n, 1);
reportedLostGt = zeros(n, 1);

for i = 1:n
    csvPath = fullfile(repoRoot, 'audit', char(names(i) + ".csv"));
    t = readtable(csvPath, 'TextType', 'string');
    if names(i) == "pilot"
        t = t(t.k == 2 & t.t == 1, :);
    end
    reportedTP(i) = sum(t.tp);
    reportedFP(i) = sum(t.fp);
    reportedF1(i) = 2 * sum(t.tp) / sum(t.gt + t.tp + t.fp);
    reportedHit(i) = nnz(t.tp > 0);
    reportedAlarm(i) = nnz(t.gt == 0 & t.fp > 0);
    if ismember('lost', t.Properties.VariableNames) && any(names(i) == ["improved", "pilot"])
        reportedLostGt(i) = sum(t.lost);
    elseif names(i) == "control"
        % control.csv uses the same ROI A boundary as pilot.csv.
        tpil = readtable(fullfile(repoRoot, 'audit', 'pilot.csv'), 'TextType', 'string');
        tpil = tpil(tpil.k == 2 & tpil.t == 1, :);
        reportedLostGt(i) = sum(tpil.lost);
    end
end
auditRef = table(names, reportedF1, reportedHit, reportedAlarm, reportedTP, reportedFP, reportedLostGt, ...
    'VariableNames', {'method','reportedF1','reportedHit','reportedAlarm', ...
    'reportedTP','reportedFP','reportedLostGt'});
end

function safetyTable = evaluateROISafetyPolicies(rawImages, gtMasks, evaluation, cfg, roiCfg)
%EVALUATEROISAFETYPOLICIES Measure effective ROI safety across all candidate ROIs.

nEval = height(evaluation);
policies = ["FullImage", "ROI_v1_detectFabricROI", "ROI_v2_detectFabricROIv2", ...
    "ROI_A_AuditReference", "ROI_New_EdgeConnected", "ROI_New_EdgeConnected_GLCMWindows"];
nP = numel(policies);
rows = cell(nP, 1);

for p = 1:nP
    pol = policies(p);
    totalPx = 0; roiPx = 0;
    gtPxSum = 0; retPxSum = 0; exclPxSum = 0;
    affectedImgs = 0; erasedImgs = 0;
    gtCompTotal = 0; compPartial = 0; compErased = 0;
    leftCuts = zeros(nEval, 1);
    rightCuts = zeros(nEval, 1);
    fallbacks = 0;

    for j = 1:nEval
        raw = rawImages{j};
        gt = gtMasks{j};
        I = preprocessImage(raw, cfg);
        [H, W] = size(I);

        switch pol
            case "FullImage"
                roi = true(H, W);
                lCut = 0; rCut = 0; fb = false;
            case "ROI_v1_detectFabricROI"
                roi = detectFabricROI(I, cfg);
                [lCut, rCut] = roiSideCuts(roi);
                fb = false;
            case "ROI_v2_detectFabricROIv2"
                roi = detectFabricROIv2(I, cfg);
                [lCut, rCut] = roiSideCuts(roi);
                fb = false;
            case "ROI_A_AuditReference"
                % Exact ROI A boundary from audit/controlROI.m for comparison only.
                rawS = im2single(raw);
                F = [mean(rawS); std(rawS, 0, 1); mean(abs(diff(rawS)))];
                F = movmean(F, 12, 2);
                center = median(F(:, round(0.4 * W):end), 2);
                flags = any(abs(F - center) > [0.055; 0.32 * center(2); 0.32 * center(3)], 1);
                last = find(movsum(flags, 20) > 13 & (1:W) < 0.35 * W, 1, 'last');
                if isempty(last)
                    last = 0;
                end
                lCut = min(W, last + 32);
                rCut = 0;
                roi = true(H, W);
                if lCut > 0
                    roi(:, 1:lCut) = false;
                end
                fb = false;
            case "ROI_New_EdgeConnected"
                [roi, info] = detectEdgeConnectedROI(I, roiCfg);
                lCut = info.leftCut; rCut = info.rightCut; fb = info.fallbackTriggered;
            case "ROI_New_EdgeConnected_GLCMWindows"
                [roiBase, info] = detectEdgeConnectedROI(I, roiCfg);
                lCut = info.leftCut; rCut = info.rightCut; fb = info.fallbackTriggered;
                w = double(cfg.glcm.windowSizePx);
                s = double(cfg.glcm.stridePx);
                rStarts = glcmWindowStarts(H, w, s);
                cStarts = glcmWindowStarts(W, w, s);
                excluded = integralImage(double(~roiBase));
                inside = (excluded(rStarts + w, cStarts + w) ...
                    - excluded(rStarts, cStarts + w) ...
                    - excluded(rStarts + w, cStarts) ...
                    + excluded(rStarts, cStarts)) == 0;
                winSupport = false(H, W);
                for c = 1:numel(cStarts)
                    cols = cStarts(c) + (0:w - 1);
                    for r = 1:numel(rStarts)
                        if inside(r, c)
                            winSupport(rStarts(r) + (0:w - 1), cols) = true;
                        end
                    end
                end
                roi = roiBase & winSupport;
        end

        totalPx = totalPx + numel(roi);
        roiPx = roiPx + nnz(roi);
        leftCuts(j) = lCut;
        rightCuts(j) = rCut;
        fallbacks = fallbacks + double(fb);

        if evaluation.is_defective(j) == 1
            gtPx = nnz(gt);
            retPx = nnz(gt & roi);
            exclPx = nnz(gt & ~roi);
            gtPxSum = gtPxSum + gtPx;
            retPxSum = retPxSum + retPx;
            exclPxSum = exclPxSum + exclPx;
            if exclPx > 0
                affectedImgs = affectedImgs + 1;
            end
            if retPx == 0
                erasedImgs = erasedImgs + 1;
            end
            cc = bwconncomp(gt, 8);
            gtCompTotal = gtCompTotal + cc.NumObjects;
            for gIdx = 1:cc.NumObjects
                pix = cc.PixelIdxList{gIdx};
                nRet = nnz(roi(pix));
                if nRet == 0
                    compErased = compErased + 1;
                elseif nRet < numel(pix)
                    compPartial = compPartial + 1;
                end
            end
        end
    end

    rows{p} = table(pol, 100 * roiPx / totalPx, mean(leftCuts), max(leftCuts), ...
        mean(rightCuts), max(rightCuts), fallbacks, ...
        gtPxSum, retPxSum, exclPxSum, 100 * retPxSum / gtPxSum, ...
        affectedImgs, gtCompTotal, compPartial, erasedImgs, compErased, ...
        'VariableNames', {'roiPolicy','meanRoiAreaPct','meanLeftCutPx','maxLeftCutPx', ...
        'meanRightCutPx','maxRightCutPx','fallbackCount', ...
        'totalGtPx','retainedGtPx','excludedGtPx','gtCoveragePct', ...
        'affectedDefectiveImages','totalGtComponents','partiallyExcludedComponents', ...
        'completelyErasedImages','completelyErasedComponents'});
end
safetyTable = vertcat(rows{:});
end

function [leftCut, rightCut] = roiSideCuts(roi)
width = size(roi, 2);
firstCol = find(roi(1, :), 1, 'first');
lastCol = find(roi(1, :), 1, 'last');
if isempty(firstCol)
    leftCut = width;
    rightCut = 0;
else
    leftCut = firstCol - 1;
    rightCut = width - lastCol;
end
end

function starts = glcmWindowStarts(lengthPx, w, s)
last = lengthPx - w + 1;
starts = 1:s:last;
if starts(end) ~= last
    starts(end + 1) = last;
end
end

function cat = classifyDefectSize(gtPx, isDefective)
if ~isDefective
    cat = "Normal";
elseif gtPx < 20
    cat = "Small (<20 px)";
elseif gtPx < 1000
    cat = "Medium (20-999 px)";
else
    cat = "Large (>=1000 px)";
end
end

function row = aggregateMetricsTable(t, cfgId, cfgGroup, method, calRoiMode, detRoiMode, calMode, calSec)
%AGGREGATEMETRICSTABLE Compute pooled (91-image) and macro (63-defective) metrics.

def = t(t.is_defective, :);
norm = t(~t.is_defective, :);

TP = sum(t.TP);
FP = sum(t.FP);
FN = sum(t.FN);
TN = sum(t.TN);

microPrecision = safeDiv(TP, TP + FP);
microRecall = safeDiv(TP, TP + FN);
microF1 = safeDiv(2 * TP, 2 * TP + FP + FN);
microIoU = safeDiv(TP, TP + FP + FN);

macroF1 = mean(def.f1, 'omitnan');
macroIoU = mean(def.iou, 'omitnan');

% Detection and localization counts.
hit1PxCount = nnz(def.hasOverlap1Px);
iouGe001Count = nnz(def.iouGe001);
iouGe010Count = nnz(def.iouGe010);
iouGe050Count = nnz(def.iouGe050);

totalGtComponents = sum(def.gtCompCount);
legacyRegionsHit1Px = sum(def.legacyRegionsHit1Px);
matchedGtRegions1to1 = sum(def.matchedGtRegions1to1);
regionRecall1to1 = safeDiv(matchedGtRegions1to1, totalGtComponents);
unmatchedPredRegions = sum(t.unmatchedPredRegions);

normalAlarmCount = nnz(norm.normalAlarm);
normalAlarmRatePct = safeDiv(100 * normalAlarmCount, height(norm));
normalFpPx = sum(norm.FP);
normalTotalPx = sum(norm.FP + norm.TN);
normalFpPixelRatePct = safeDiv(100 * normalFpPx, normalTotalPx);
normalMeanPredAreaPx = mean(norm.predictedPx, 'omitnan');

% Defective-image area metrics.
defAreaMAE = mean(def.absAreaErrorPx, 'omitnan');
defAreaMedianAE = median(def.absAreaErrorPx, 'omitnan');
defMeanSignedAreaError = mean(def.signedAreaErrorPx, 'omitnan');
within25Count = nnz(def.within25Pct);

% Effective ROI safety metrics.
meanRoiAreaPct = mean(t.roiAreaPct, 'omitnan');
totalGtPx = sum(def.gtPx);
retainedGtPx = sum(def.retainedGtPx);
excludedGtPx = sum(def.excludedGtPx);
gtCoveragePct = safeDiv(100 * retainedGtPx, totalGtPx);
affectedImagesCount = nnz(def.imageAffectedByROI);
partialCompCount = sum(def.gtCompPartiallyExcluded);
erasedImagesCount = nnz(def.imageCompletelyErased);
erasedCompCount = sum(def.gtCompCompletelyErased);

% Spatial FP diagnostics.
fpFirst512Px = sum(t.fpFirst512Px);
fpOutside512Px = sum(t.fpOutside512Px);
fpTransitionBandPx = sum(t.fpTransitionBandPx);
fpFirst512SharePct = safeDiv(100 * fpFirst512Px, FP);
meanFpFirst512RatePct = mean(t.fpFirst512RatePct, 'omitnan');
meanFpOutside512RatePct = mean(t.fpOutside512RatePct, 'omitnan');
meanFpTransitionRatePct = mean(t.fpTransitionBandRatePct, 'omitnan');

meanRuntimeSec = mean(t.runtimeSec, 'omitnan');
totalEvalRuntimeSec = sum(t.runtimeSec);

row = table(cfgId, cfgGroup, method, calRoiMode, detRoiMode, calMode, ...
    height(t), height(def), height(norm), ...
    TP, FP, FN, TN, microPrecision, microRecall, microF1, microIoU, ...
    macroF1, macroIoU, ...
    hit1PxCount, iouGe001Count, iouGe010Count, iouGe050Count, ...
    totalGtComponents, legacyRegionsHit1Px, matchedGtRegions1to1, regionRecall1to1, unmatchedPredRegions, ...
    normalAlarmCount, normalAlarmRatePct, normalFpPx, normalFpPixelRatePct, normalMeanPredAreaPx, ...
    defAreaMAE, defAreaMedianAE, defMeanSignedAreaError, within25Count, ...
    meanRoiAreaPct, totalGtPx, retainedGtPx, excludedGtPx, gtCoveragePct, ...
    affectedImagesCount, partialCompCount, erasedImagesCount, erasedCompCount, ...
    fpFirst512Px, fpOutside512Px, fpTransitionBandPx, fpFirst512SharePct, ...
    meanFpFirst512RatePct, meanFpOutside512RatePct, meanFpTransitionRatePct, ...
    calSec, meanRuntimeSec, totalEvalRuntimeSec, ...
    'VariableNames', {'configId','configGroup','method','calRoiMode','detRoiMode','calMode', ...
    'imageCount','defectiveCount','normalCount', ...
    'TP','FP','FN','TN','microPrecision','microRecall','microF1','microIoU', ...
    'macroF1','macroIoU', ...
    'hit1PxCount','iouGe001Count','iouGe010Count','iouGe050Count', ...
    'totalGtComponents','legacyRegionsHit1Px','matchedGtRegions1to1','regionRecall1to1','unmatchedPredRegions', ...
    'normalAlarmCount','normalAlarmRatePct','normalFpPx','normalFpPixelRatePct','normalMeanPredAreaPx', ...
    'defectiveAreaMAE','defectiveAreaMedianAE','defectiveMeanSignedAreaError','within25Count', ...
    'meanRoiAreaPct','totalGtPx','retainedGtPx','excludedGtPx','gtCoveragePct', ...
    'affectedImagesCount','partiallyExcludedComponents','erasedImagesCount','erasedComponentsCount', ...
    'fpFirst512Px','fpOutside512Px','fpTransitionBandPx','fpFirst512SharePct', ...
    'meanFpFirst512RatePct','meanFpOutside512RatePct','meanFpTransitionRatePct', ...
    'calibrationRuntimeSec','meanDetectionRuntimeSec','totalDetectionRuntimeSec'});
end

function outTable = buildStratifiedTable(subTable, groupColName)
%BUILDSTRATIFIEDTABLE Summarize metrics stratified by configId and one grouping column.

configs = unique(subTable.configId, 'stable');
groups = unique(subTable.(groupColName), 'stable');
blocks = cell(numel(configs) * numel(groups), 1);
idx = 0;

for c = 1:numel(configs)
    cRows = subTable(subTable.configId == configs(c), :);
    for g = 1:numel(groups)
        gRows = cRows(cRows.(groupColName) == groups(g), :);
        if isempty(gRows)
            continue;
        end
        idx = idx + 1;
        s = aggregateMetricsTable(gRows, gRows.configId(1), gRows.configGroup(1), ...
            gRows.method(1), gRows.calRoiMode(1), gRows.detRoiMode(1), gRows.calMode(1), NaN);
        s = addvars(s, groups(g), 'After', 'configId', 'NewVariableNames', groupColName);
        blocks{idx} = s;
    end
end
outTable = vertcat(blocks{1:idx});
end

function val = safeDiv(num, denom)
if denom > 0
    val = num / denom;
else
    val = NaN;
end
end
