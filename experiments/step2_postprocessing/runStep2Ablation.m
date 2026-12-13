function summaryTable = runStep2Ablation(generateFigures)
%RUNSTEP2ABLATION Execute Step 2 postprocessing and small-defect recovery experiments.
% Freezes the Improved DoG [2, 8] detector, preprocessing, Step 1 edge-connected
% ROI, and saved Step 1 Configuration B & D calibration references. Reuses
% score maps computed once per image to run E00 through E06 strictly on the
% verified seed-42 development split (56 calibration / 91 evaluation).
%
% Outputs written to:
%   results/metrics/step2_postprocessing/*.csv (11 tables)
%   results/figures/step2_postprocessing/*.png (diagnostic visual comparisons)

if nargin < 1 || isempty(generateFigures)
    generateFigures = true;
end

scriptDir = fileparts(mfilename('fullpath'));
repoRoot = fileparts(fileparts(scriptDir));
step1Dir = fullfile(repoRoot, 'experiments', 'step1_roi_ablation');

originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(repoRoot, 'config'), ...
    fullfile(repoRoot, 'src'), ...
    fullfile(repoRoot, 'experiments'), ...
    step1Dir, ...
    scriptDir);

metricsDir = fullfile(repoRoot, 'results', 'metrics', 'step2_postprocessing');
figDir = fullfile(repoRoot, 'results', 'figures', 'step2_postprocessing');
for d = {metricsDir, figDir}
    if ~isfolder(d{1})
        mkdir(d{1});
    end
end

cfg = defaultConfig();
roiCfg = defaultStep1ROIConfig();
regionIoUThreshold = 0.10;

fprintf('=== Step 2: Loading verified seed-42 dev split & saved Step 1 references ===\n');
[calibration, evaluation] = loadDevSplitStep1(repoRoot);
nEval = height(evaluation);

% Load compatible saved Step 1 calibration references (or rebuild identically if missing).
refMatPath = fullfile(repoRoot, 'results', 'calibration', 'step1_roi_ablation', 'step1_references.mat');
if isfile(refMatPath)
    loaded = load(refMatPath, 'refsByConfig', 'cfg', 'roiCfg');
    assert(isequal(loaded.cfg, cfg) && isequal(loaded.roiCfg, roiCfg), ...
        'runStep2Ablation:IncompatibleStep1Ref', ...
        'Saved Step 1 references do not match current defaultConfig or defaultStep1ROIConfig.');
    refsB = loaded.refsByConfig.improved_B;
    refsD = loaded.refsByConfig.improved_D;
    refSource = "saved-step1-mat";
else
    fprintf('Saved Step 1 MAT not found; regenerating B and D via exact Step 1 calibration...\n');
    [refsB, ~, ~] = calibrateStep1(calibration, repoRoot, 'improved', 'edge_connected', 'original', cfg, roiCfg);
    [refsD, ~, ~] = calibrateStep1(calibration, repoRoot, 'improved', 'edge_connected', 'robust', cfg, roiCfg);
    refSource = "regenerated-step1";
end
fprintf('Loaded Step 1 B and D references (%s).\n', refSource);

% Precompute preprocessed image, edge-connected ROI, and DoG [2, 8] score ONCE
% for each of the 91 development evaluation images (frozen across all Step 2 runs).
rawImages = cell(nEval, 1);
gtMasks = cell(nEval, 1);
gtAreas = zeros(nEval, 1);

cacheTemplate = struct('score', [], 'effectiveROI', [], 'transitionBandMask', [], ...
    'leftCut', 0, 'rightCut', 0, 'threshold', 0, 'detectorRuntimeSec', 0);
cacheB = repmat(cacheTemplate, nEval, 1);
cacheD = repmat(cacheTemplate, nEval, 1);

for j = 1:nEval
    row = evaluation(j, :);
    raw = imread(fullfile(repoRoot, row.image_path));
    rawImages{j} = raw;
    if row.is_defective == 1
        gt = logical(imread(fullfile(repoRoot, row.mask_path)));
    else
        gt = false(size(raw));
    end
    gtMasks{j} = gt;
    gtAreas(j) = nnz(gt);

    tDet = tic;
    I = preprocessImage(raw, cfg);
    [effROI, roiInfo] = detectEdgeConnectedROI(I, roiCfg);
    cols = find(effROI(1, :));
    score = zeros(size(I));
    if ~isempty(cols)
        J = I(:, cols);
        sig = cfg.improved.sigmaPx;
        score(:, cols) = abs(imgaussfilt(J, sig(1), 'Padding', 'symmetric') - ...
            imgaussfilt(J, sig(2), 'Padding', 'symmetric'));
    end
    detSec = toc(tDet);

    fRefB = refsB(string({refsB.fabricType}) == row.fabric_type);
    fRefD = refsD(string({refsD.fabricType}) == row.fabric_type);

    cacheB(j).score = score;
    cacheB(j).effectiveROI = effROI;
    cacheB(j).transitionBandMask = roiInfo.transitionBandMask;
    cacheB(j).leftCut = roiInfo.leftCut;
    cacheB(j).rightCut = roiInfo.rightCut;
    cacheB(j).threshold = fRefB.model.threshold;
    cacheB(j).detectorRuntimeSec = detSec;

    cacheD(j) = cacheB(j);
    cacheD(j).threshold = fRefD.model.threshold;
end
fprintf('Precomputed frozen DoG [2, 8] scores and Step 1 ROIs for %d dev images (total %.2f s).\n', ...
    nEval, sum([cacheB.detectorRuntimeSec]));

% -------------------------------------------------------------------------
% Experiment E00: Exact Reproduction of Step 1 B and D + Stage Loss Analysis
% -------------------------------------------------------------------------
fprintf('\n=== E00: Reproducing Step 1 B & D and analyzing per-stage losses ===\n');
ppOrig = defaultStep2Config('P0_Original', 'E00');
[sumB0, perImgB0, stageB0] = runSingleCandidate("B_P0_Original", "B", cacheB, evaluation, gtMasks, ppOrig, regionIoUThreshold, true);
[sumD0, perImgD0, stageD0] = runSingleCandidate("D_P0_Original", "D", cacheD, evaluation, gtMasks, ppOrig, regionIoUThreshold, true);

step1SummaryPath = fullfile(repoRoot, 'results', 'metrics', 'step1_roi_ablation', 'ablation_summary.csv');
step1Summary = readtable(step1SummaryPath, 'TextType', 'string');
reproTable = buildStep1ReproductionTable(sumB0, sumD0, step1Summary);
writetable(reproTable, fullfile(metricsDir, 'step1_reproduction.csv'));

stageLossTable = [stageB0; stageD0];
writetable(stageLossTable, fullfile(metricsDir, 'postprocessing_stage_losses.csv'));
disp(reproTable);

% -------------------------------------------------------------------------
% Build Controlled Candidate Lists for E01 - E05 (Primary Screening on Config B)
% -------------------------------------------------------------------------
screenList = {};

% E01: Morphological Opening Ablation (open=0 vs open=1 with close=2, minArea=20)
pp = defaultStep2Config('E01_Open0_Close2_Min20', 'E01_Opening');
pp.openingRadiusPx = 0; pp.closingRadiusPx = 2; pp.minAreaPx = 20;
screenList{end + 1} = pp;

% E02: Minimum Component Area Ablation (minArea in [0, 5, 10, 20] x open in [1, 0])
for openR = [1, 0]
    for minA = [0, 5, 10]
        pp = defaultStep2Config(sprintf('E02_Open%d_Close2_Min%d', openR, minA), 'E02_MinArea');
        pp.openingRadiusPx = openR;
        pp.closingRadiusPx = 2;
        pp.minAreaPx = minA;
        screenList{end + 1} = pp; %#ok<AGROW>
    end
end

% E03: Morphological Closing Ablation (close in [0, 1, 2] on 2 promising E01/E02 pairs)
% Pair 1: open=1, minArea=10 (already has close=2 in E02)
% Pair 2: open=0, minArea=20 (already has close=2 in E01)
for closeR = [0, 1]
    pp1 = defaultStep2Config(sprintf('E03_Open1_Close%d_Min10', closeR), 'E03_Closing');
    pp1.openingRadiusPx = 1; pp1.closingRadiusPx = closeR; pp1.minAreaPx = 10;
    screenList{end + 1} = pp1; %#ok<AGROW>

    pp2 = defaultStep2Config(sprintf('E03_Open0_Close%d_Min20', closeR), 'E03_Closing');
    pp2.openingRadiusPx = 0; pp2.closingRadiusPx = closeR; pp2.minAreaPx = 20;
    screenList{end + 1} = pp2; %#ok<AGROW>
end

% E04: Hysteresis Thresholding (isolated with original morphology open=1, close=2, minArea=20)
hystSpecs = { ...
    'E04_H1_100_090', 1.00, 0.90; ...
    'E04_H2_100_080', 1.00, 0.80; ...
    'E04_H3_100_065', 1.00, 0.65; ...
    'E04_H4_115_080', 1.15, 0.80; ...
    'E04_H5_125_085', 1.25, 0.85  ...
    };
for k = 1:size(hystSpecs, 1)
    pp = defaultStep2Config(hystSpecs{k, 1}, 'E04_Hysteresis');
    pp.useHysteresis = true;
    pp.highMultiplier = hystSpecs{k, 2};
    pp.lowMultiplier = hystSpecs{k, 3};
    screenList{end + 1} = pp; %#ok<AGROW>
end

% E05: Confidence-Aware Component Filtering (explicit small candidate set + mean check + shape control)
confSpecs = { ...
    'E05_C1_Open1_S6_P135',         1, 2, 20, 6, 1.35, 0.00, false; ...
    'E05_C2_Open1_S6_P150',         1, 2, 20, 6, 1.50, 0.00, false; ...
    'E05_C3_Open1_S5_P135',         1, 2, 20, 5, 1.35, 0.00, false; ...
    'E05_C4_Open1_S3_P150',         1, 2, 20, 3, 1.50, 0.00, false; ...
    'E05_C5_Open1_S6_P115',         1, 2, 20, 6, 1.15, 0.00, false; ...
    'E05_C6_Open1_S6_P135_M118',    1, 2, 20, 6, 1.35, 1.18, false; ...
    'E05_C7_Open0_S6_P135',         0, 2, 20, 6, 1.35, 0.00, false; ...
    'E05_C8_Open1_S10_P135_M118',   1, 2, 20, 10, 1.35, 1.18, false; ...
    'E05_C9_Open0_ShapeCtrl',       0, 2, 20, 20, 9.99, 0.00, true  ...
    };
for k = 1:size(confSpecs, 1)
    pp = defaultStep2Config(confSpecs{k, 1}, 'E05_Confidence');
    pp.openingRadiusPx = confSpecs{k, 2};
    pp.closingRadiusPx = confSpecs{k, 3};
    pp.standardMinAreaPx = confSpecs{k, 4};
    pp.smallMinAreaPx = confSpecs{k, 5};
    pp.strongPeakRatio = confSpecs{k, 6};
    pp.minMeanRatio = confSpecs{k, 7};
    pp.useConfidenceFilter = ~confSpecs{k, 8};
    pp.useShapeControl = confSpecs{k, 8};
    if pp.useShapeControl
        pp.experimentGroup = "E05_ShapeControl";
    end
    screenList{end + 1} = pp; %#ok<AGROW>
end

fprintf('\n=== Running E01-E05 controlled screening on Config B (%d candidates) ===\n', numel(screenList));
allSummaryRows = {sumB0; sumD0};
allPerImgRows = {perImgB0; perImgD0};
compDiagRows = {};

screenSummariesB = cell(numel(screenList), 1);
for s = 1:numel(screenList)
    pp = screenList{s};
    cfgId = "B_" + pp.name;
    [sRow, pTbl, ~, cDiag] = runSingleCandidate(cfgId, "B", cacheB, evaluation, gtMasks, pp, regionIoUThreshold, false);
    allSummaryRows{end + 1} = sRow; %#ok<AGROW>
    allPerImgRows{end + 1} = pTbl; %#ok<AGROW>
    screenSummariesB{s} = sRow;
    if pp.useConfidenceFilter || pp.useShapeControl
        compDiagRows{end + 1} = cDiag; %#ok<AGROW>
    end
    fprintf('  %-30s | Hit=%2.0f IoU10=%2.0f IoU50=%2.0f | Reg=%2.0f/76 | F1=%.4f mIoU=%.3f | Alarm=%2.0f/28 | MedAE=%4.0f\n', ...
        cfgId, sRow.hit1PxCount, sRow.iouGe010Count, sRow.iouGe050Count, ...
        sRow.matchedGtRegions1to1, sRow.microF1, sRow.macroIoU, ...
        sRow.normalAlarmCount, sRow.defectiveAreaMedianAE);
end
screenTblB = vertcat(screenSummariesB{:});

% -------------------------------------------------------------------------
% Experiment E06: Shortlist P0..P4 via explicit multi-criteria selection policy
% and evaluate on BOTH Config B and Config D!
% -------------------------------------------------------------------------
fprintf('\n=== E06: Selecting shortlisted candidates P0-P4 and evaluating on B and D ===\n');
p1Cfg = pickBestCandidate(screenTblB, screenList, ["E01_Opening", "E02_MinArea", "E03_Closing"], 3);
p2Cfg = pickBestCandidate(screenTblB, screenList, "E04_Hysteresis", 3);
p3Cfg = pickBestCandidate(screenTblB, screenList, "E05_Confidence", 3);

% Construct P4 as a limited, interpretable combination of the strongest
% hysteresis (P2) and confidence-aware / morphology settings (P1/P3).
p4Cfg = p2Cfg;
p4Cfg.name = "P4_Combined_Hyst_Conf";
p4Cfg.experimentGroup = "E06_Combined";
p4Cfg.useConfidenceFilter = true;
p4Cfg.standardMinAreaPx = 20;
p4Cfg.smallMinAreaPx = max(6, p3Cfg.smallMinAreaPx);
p4Cfg.strongPeakRatio = p3Cfg.strongPeakRatio;
p4Cfg.minMeanRatio = p3Cfg.minMeanRatio;

% Also evaluate one clean no-opening hysteresis-confidence control if P1 preferred open=0.
p4AltCfg = p4Cfg;
p4AltCfg.name = "P4b_H4_Open0_Min20";
p4AltCfg.experimentGroup = "E06_Combined";
p4AltCfg.openingRadiusPx = 0;
p4AltCfg.closingRadiusPx = 2;
p4AltCfg.useHysteresis = true;
p4AltCfg.highMultiplier = 1.25;
p4AltCfg.lowMultiplier = 0.85;
p4AltCfg.useConfidenceFilter = false;
p4AltCfg.minAreaPx = 20;

fprintf('Shortlisted on B:\n');
fprintf('  P0: %s\n', ppOrig.name);
fprintf('  P1 (Best simple morph): %s\n', p1Cfg.name);
fprintf('  P2 (Best hysteresis)  : %s\n', p2Cfg.name);
fprintf('  P3 (Best conf filter) : %s\n', p3Cfg.name);
fprintf('  P4 (Limited combined) : %s (H=%.2f/%.2f, open=%d, close=%d, S=%d, P>=%.2f, M>=%.2f)\n', ...
    p4Cfg.name, p4Cfg.highMultiplier, p4Cfg.lowMultiplier, p4Cfg.openingRadiusPx, ...
    p4Cfg.closingRadiusPx, p4Cfg.smallMinAreaPx, p4Cfg.strongPeakRatio, p4Cfg.minMeanRatio);

% Run P4 and P4b on Config B, and run P1, P2, P3, P4, P4b on Config D!
extraRuns = { ...
    "B_P4_Combined",  "B", cacheB, p4Cfg; ...
    "B_P4b_HystNoOpen","B", cacheB, p4AltCfg; ...
    "D_P1_" + p1Cfg.name, "D", cacheD, tagGroup(p1Cfg, "E06_Shortlist_D"); ...
    "D_P2_" + p2Cfg.name, "D", cacheD, tagGroup(p2Cfg, "E06_Shortlist_D"); ...
    "D_P3_" + p3Cfg.name, "D", cacheD, tagGroup(p3Cfg, "E06_Shortlist_D"); ...
    "D_P4_Combined",  "D", cacheD, tagGroup(p4Cfg, "E06_Shortlist_D"); ...
    "D_P4b_HystNoOpen","D", cacheD, tagGroup(p4AltCfg, "E06_Shortlist_D") ...
    };

for r = 1:size(extraRuns, 1)
    cId = extraRuns{r, 1};
    baseName = extraRuns{r, 2};
    cData = extraRuns{r, 3};
    pp = extraRuns{r, 4};
    [sRow, pTbl, ~, cDiag] = runSingleCandidate(cId, baseName, cData, evaluation, gtMasks, pp, regionIoUThreshold, false);
    allSummaryRows{end + 1} = sRow; %#ok<AGROW>
    allPerImgRows{end + 1} = pTbl; %#ok<AGROW>
    if pp.useConfidenceFilter || pp.useShapeControl
        compDiagRows{end + 1} = cDiag; %#ok<AGROW>
    end
    fprintf('  %-30s | Hit=%2.0f IoU10=%2.0f IoU50=%2.0f | Reg=%2.0f/76 | F1=%.4f mIoU=%.3f | Alarm=%2.0f/28 | MedAE=%4.0f\n', ...
        cId, sRow.hit1PxCount, sRow.iouGe010Count, sRow.iouGe050Count, ...
        sRow.matchedGtRegions1to1, sRow.microF1, sRow.macroIoU, ...
        sRow.normalAlarmCount, sRow.defectiveAreaMedianAE);
end

summaryTable = vertcat(allSummaryRows{:});
perImageTable = vertcat(allPerImgRows{:});
compDiagTable = vertcat(compDiagRows{:});

% Mark selection status clearly on summaryTable and write selected_configurations.csv.
shortlistIds = [ ...
    "B_P0_Original"; "B_" + p1Cfg.name; "B_" + p2Cfg.name; "B_" + p3Cfg.name; ...
    "B_P4_Combined"; "B_P4b_HystNoOpen"; ...
    "D_P0_Original"; "D_P1_" + p1Cfg.name; "D_P2_" + p2Cfg.name; ...
    "D_P3_" + p3Cfg.name; "D_P4_Combined"; "D_P4b_HystNoOpen"];

summaryTable.selectionStatus = repmat("screened", height(summaryTable), 1);
summaryTable.selectionStatus(ismember(summaryTable.configId, shortlistIds)) = "shortlisted";

% Identify top overall balanced candidate among shortlisted rows with normalAlarmCount <= 3.
shortTbl = summaryTable(ismember(summaryTable.configId, shortlistIds), :);
eligible = shortTbl(shortTbl.normalAlarmCount <= 3, :);
if isempty(eligible)
    eligible = shortTbl;
end
scoresRank = computeCompositeScore(eligible);
[~, bestIdx] = max(scoresRank);
bestConfigId = eligible.configId(bestIdx);
summaryTable.selectionStatus(summaryTable.configId == bestConfigId) = "recommended_step2";
fprintf('\nRecommended Step 2 candidate (by pre-documented multi-criteria policy): %s\n', bestConfigId);

selectedTable = summaryTable(ismember(summaryTable.configId, shortlistIds), :);

% Write core summary, per-image, component-filter, and selected CSVs.
writetable(summaryTable, fullfile(metricsDir, 'experiment_summary.csv'));
writetable(perImageTable, fullfile(metricsDir, 'per_image_metrics.csv'));
writetable(compDiagTable, fullfile(metricsDir, 'component_filter_diagnostics.csv'));
writetable(selectedTable, fullfile(metricsDir, 'selected_configurations.csv'));

% -------------------------------------------------------------------------
% Small Defect Recovery (<20 px), Watchlist, and Stratified Breakdowns
% -------------------------------------------------------------------------
smallDefIds = evaluation.image_id(evaluation.is_defective == 1 & gtAreas < 20);
smallRecoveryTable = perImageTable(ismember(perImageTable.image_id, smallDefIds), :);
smallRecoveryTable = sortrows(smallRecoveryTable, {'image_id', 'baseConfig', 'configId'});
writetable(smallRecoveryTable, fullfile(metricsDir, 'small_defect_recovery.csv'));

namedWatchlist = [ ...
    "0094_027_05"; "0092_030_01"; "0091_030_01"; "0062_022_00"; ...
    "0102_010_03"; "0016_006_02"; "0005_002_01"; "0002_002_00"; ...
    "0013_000_05"; "0002_000_02"; "0006_000_05"; "0009_000_06"];
watchlistIds = unique([smallDefIds; namedWatchlist], 'stable');
assert(all(ismember(watchlistIds, evaluation.image_id)), ...
    'runStep2Ablation:InvalidWatchlist', 'All watchlist IDs must be in dev evaluation.');

% Keep watchlist readable across all shortlisted configs + original baselines.
watchlistTable = perImageTable(ismember(perImageTable.image_id, watchlistIds) & ...
    ismember(perImageTable.configId, shortlistIds), :);
watchlistTable = sortrows(watchlistTable, {'image_id', 'baseConfig', 'configId'});
writetable(watchlistTable, fullfile(metricsDir, 'watchlist_results.csv'));

% Stratified breakdowns (Fabric, Defect Code, Defect Size) across shortlisted configs.
shortPerImg = perImageTable(ismember(perImageTable.configId, shortlistIds), :);
fabricBreakdown = buildStratifiedStep2(shortPerImg, 'fabric_type');
defectBreakdown = buildStratifiedStep2(shortPerImg(shortPerImg.is_defective, :), 'defect_code');
sizeBreakdown = buildStratifiedStep2(shortPerImg(shortPerImg.is_defective, :), 'defectSizeCategory');

writetable(fabricBreakdown, fullfile(metricsDir, 'fabric_breakdown.csv'));
writetable(defectBreakdown, fullfile(metricsDir, 'defect_breakdown.csv'));
writetable(sizeBreakdown, fullfile(metricsDir, 'defect_size_breakdown.csv'));

% -------------------------------------------------------------------------
% Generate Diagnostic Figures for P0..P4 on Config B
% -------------------------------------------------------------------------
if generateFigures
    fprintf('\n=== Generating Step 2 diagnostic figures ===\n');
    shortCfgsB = struct('P0', ppOrig, 'P1', p1Cfg, 'P2', p2Cfg, 'P3', p3Cfg, 'P4', p4Cfg);
    figs = generateStep2Figures(evaluation, rawImages, gtMasks, cacheB, shortCfgsB, figDir);
    fprintf('Generated %d diagnostic figures in %s.\n', numel(figs), figDir);
end

fprintf('\n=== Step 2 Postprocessing Ablation Complete ===\n');
end

function [sumRow, perImgTbl, stageTbl, compDiagTbl] = runSingleCandidate( ...
    configId, baseConfig, cache, evaluation, gtMasks, ppCfg, regionIoUThreshold, recordStages)
%RUNSINGLECANDIDATE Evaluate one postprocessing config over all 91 dev images.

nEval = height(evaluation);
rowsCell = cell(nEval, 1);
stageCell = cell(nEval, 1);
compRows = {};

for j = 1:nEval
    row = evaluation(j, :);
    gt = gtMasks{j};
    c = cache(j);

    [finalMask, diag] = postprocessStep2(c.score, c.threshold, c.effectiveROI, ppCfg);
    rec = evaluateMetricsStep1(finalMask, diag.baseRawMask, gt, ...
        c.effectiveROI, c.transitionBandMask, row.is_defective == 1, regionIoUThreshold);

    % Postprocessing-specific pixel and region loss diagnostics.
    rawTP = nnz(diag.baseRawMask & gt);
    rawFP = nnz(diag.baseRawMask & ~gt);
    removedTP = nnz(diag.baseRawMask & ~finalMask & gt);
    removedFP = nnz(diag.baseRawMask & ~finalMask & ~gt);
    addedTP = nnz(~diag.baseRawMask & finalMask & gt);
    addedFP = nnz(~diag.baseRawMask & finalMask & ~gt);

    rawHit = (rec.gtPx > 0) && (rawTP > 0);
    lostImageAfterPP = rawHit && (rec.TP == 0);

    gtCC = bwconncomp(gt, 8);
    rawRegionsHit = 0;
    lostRegionsAfterPP = 0;
    for gIdx = 1:gtCC.NumObjects
        pix = gtCC.PixelIdxList{gIdx};
        if any(diag.baseRawMask(pix))
            rawRegionsHit = rawRegionsHit + 1;
            if ~any(finalMask(pix))
                lostRegionsAfterPP = lostRegionsAfterPP + 1;
            end
        end
    end

    % Track stage TP/FP for every image so watchlist reports exact morphology progression.
    openTP = nnz(diag.afterOpenMask & gt);
    openFP = nnz(diag.afterOpenMask & ~gt);
    closeTP = nnz(diag.afterCloseMask & gt);
    closeFP = nnz(diag.afterCloseMask & ~gt);

    sizeCat = classifySizeStep2(rec.gtPx, row.is_defective == 1);
    rowsCell{j} = table(configId, string(baseConfig), ppCfg.experimentGroup, ...
        ppCfg.openingRadiusPx, ppCfg.closingRadiusPx, ppCfg.minAreaPx, ...
        ppCfg.useHysteresis, ppCfg.highMultiplier, ppCfg.lowMultiplier, ...
        ppCfg.useConfidenceFilter, ppCfg.standardMinAreaPx, ppCfg.smallMinAreaPx, ...
        ppCfg.strongPeakRatio, ppCfg.minMeanRatio, ppCfg.useShapeControl, ...
        row.image_id, row.fabric_type, row.defect_code, logical(row.is_defective == 1), sizeCat, ...
        rec.gtPx, rec.retainedGtPx, rec.excludedGtPx, rec.imageCompletelyErased, rec.gtCompCompletelyErased, ...
        rawTP, rawFP, openTP, openFP, closeTP, closeFP, ...
        rec.TP, rec.FP, rec.FN, rec.TN, rec.precision, rec.recall, rec.f1, rec.iou, ...
        rec.predictedPx, rec.predCompCount, rec.hasOverlap1Px, rec.iouGe001, rec.iouGe010, rec.iouGe050, ...
        rec.gtCompCount, rec.legacyRegionsHit1Px, rec.matchedGtRegions1to1, rec.unmatchedPredRegions, ...
        rec.normalAlarm, rec.signedAreaErrorPx, rec.absAreaErrorPx, rec.within25Pct, ...
        removedTP, removedFP, addedTP, addedFP, lostImageAfterPP, rawRegionsHit, lostRegionsAfterPP, ...
        diag.hysteresisAddedPx, diag.hysteresisRetainedRawPx, ...
        diag.totalComponentsBeforeFilter, diag.componentsRetained, ...
        diag.smallComponentsRetained, diag.componentsRejected, ...
        rec.fpFirst512Px, rec.fpOutside512Px, diag.runtimeSec, c.detectorRuntimeSec, ...
        'VariableNames', {'configId','baseConfig','experimentGroup', ...
        'openingRadiusPx','closingRadiusPx','minAreaPx', ...
        'useHysteresis','highMultiplier','lowMultiplier', ...
        'useConfidenceFilter','standardMinAreaPx','smallMinAreaPx', ...
        'strongPeakRatio','minMeanRatio','useShapeControl', ...
        'image_id','fabric_type','defect_code','is_defective','defectSizeCategory', ...
        'gtPx','retainedGtPx','excludedGtPx','imageCompletelyErased','gtCompCompletelyErased', ...
        'rawTP','rawFP','openTP','openFP','closeTP','closeFP', ...
        'TP','FP','FN','TN','precision','recall','f1','iou', ...
        'predictedPx','predCompCount','hasOverlap1Px','iouGe001','iouGe010','iouGe050', ...
        'gtCompCount','legacyRegionsHit1Px','matchedGtRegions1to1','unmatchedPredRegions', ...
        'normalAlarm','signedAreaErrorPx','absAreaErrorPx','within25Pct', ...
        'removedTP','removedFP','addedTP','addedFP','lostImageAfterPP','rawRegionsHit','lostRegionsAfterPP', ...
        'hysteresisAddedPx','hysteresisRetainedRawPx', ...
        'totalComponentsBeforeFilter','componentsRetained', ...
        'smallComponentsRetained','componentsRejected', ...
        'fpFirst512Px','fpOutside512Px','postprocRuntimeSec','detectorRuntimeSec'});

    if recordStages
        mRaw = diag.baseRawMask;
        mOpen = diag.afterOpenMask;
        mClose = diag.afterCloseMask;
        mMinA = bwareaopen(mClose, double(ppCfg.minAreaPx), 8);
        mFin = mMinA & c.effectiveROI;
        stageCell{j} = table(configId, string(baseConfig), row.image_id, row.fabric_type, ...
            row.defect_code, logical(row.is_defective == 1), rec.gtPx, rec.excludedGtPx, ...
            nnz(mRaw & gt), nnz(mRaw & ~gt), nnz(~mRaw & gt), nnz(mRaw), ...
            nnz(mOpen & gt), nnz(mOpen & ~gt), nnz(~mOpen & gt), nnz(mOpen), ...
            nnz(mClose & gt), nnz(mClose & ~gt), nnz(~mClose & gt), nnz(mClose), ...
            nnz(mMinA & gt), nnz(mMinA & ~gt), nnz(~mMinA & gt), nnz(mMinA), ...
            nnz(mFin & gt), nnz(mFin & ~gt), nnz(~mFin & gt), nnz(mFin), ...
            'VariableNames', {'configId','baseConfig','image_id','fabric_type', ...
            'defect_code','is_defective','gtPx','roiExcludedGtPx', ...
            'rawTP','rawFP','rawFN','rawArea', ...
            'openTP','openFP','openFN','openArea', ...
            'closeTP','closeFP','closeFN','closeArea', ...
            'minAreaTP','minAreaFP','minAreaFN','minAreaTotal', ...
            'finalTP','finalFP','finalFN','finalArea'});
    end

    if (ppCfg.useConfidenceFilter || ppCfg.useShapeControl) && diag.totalComponentsBeforeFilter > 0
        % Record summary of small (<standardMinArea) components kept vs rejected.
        smallIdx = find(diag.compAreas < ppCfg.standardMinAreaPx);
        if ~isempty(smallIdx)
            nKeepS = nnz(diag.compKept(smallIdx));
            nRejS = nnz(~diag.compKept(smallIdx));
            maxKeptPeak = 0;
            if nKeepS > 0
                maxKeptPeak = max(diag.compPeakRatios(smallIdx(diag.compKept(smallIdx))));
            end
            maxRejPeak = 0;
            if nRejS > 0
                maxRejPeak = max(diag.compPeakRatios(smallIdx(~diag.compKept(smallIdx))));
            end
            compRows{end + 1} = table(configId, string(baseConfig), row.image_id, ...
                logical(row.is_defective == 1), rec.gtPx, numel(smallIdx), nKeepS, nRejS, ...
                maxKeptPeak, maxRejPeak, rec.TP, rec.FP, ...
                'VariableNames', {'configId','baseConfig','image_id','is_defective','gtPx', ...
                'smallCandidatesTotal','smallRetained','smallRejected', ...
                'maxRetainedSmallPeakRatio','maxRejectedSmallPeakRatio','finalTP','finalFP'}); %#ok<AGROW>
        end
    end
end

perImgTbl = vertcat(rowsCell{:});
sumRow = aggregateStep2Table(perImgTbl, ppCfg, configId, baseConfig);
if recordStages
    stageTbl = vertcat(stageCell{:});
else
    stageTbl = table();
end
if ~isempty(compRows)
    compDiagTbl = vertcat(compRows{:});
else
    compDiagTbl = table();
end
end

function row = aggregateStep2Table(t, ppCfg, configId, baseConfig)
%AGGREGATESTEP2TABLE Compute pooled (91-image) and macro (63-defective) Step 2 metrics.

def = t(t.is_defective, :);
norm = t(~t.is_defective, :);

TP = sum(t.TP); FP = sum(t.FP); FN = sum(t.FN); TN = sum(t.TN);
microPrecision = safeDiv(TP, TP + FP);
microRecall = safeDiv(TP, TP + FN);
microF1 = safeDiv(2 * TP, 2 * TP + FP + FN);
microIoU = safeDiv(TP, TP + FP + FN);
macroF1 = mean(def.f1, 'omitnan');
macroIoU = mean(def.iou, 'omitnan');

smallDef = def(def.gtPx < 20, :);
smallHitCount = nnz(smallDef.hasOverlap1Px);
smallIoU10Count = nnz(smallDef.iouGe010);

lostWatchIds = ["0030_019_02","0032_019_02","0033_019_02","0109_025_03","0094_027_05","0092_030_01"];
lostWatchRows = def(ismember(def.image_id, lostWatchIds), :);
recoveredSixCount = nnz(lostWatchRows.hasOverlap1Px);

normalAlarmCount = nnz(norm.normalAlarm);
normalFpPixelRatePct = safeDiv(100 * sum(norm.FP), sum(norm.FP + norm.TN));

row = table(configId, string(baseConfig), ppCfg.experimentGroup, "dev_seed42_56cal_91eval", ...
    ppCfg.openingRadiusPx, ppCfg.closingRadiusPx, ppCfg.minAreaPx, ...
    ppCfg.useHysteresis, ppCfg.highMultiplier, ppCfg.lowMultiplier, ...
    ppCfg.useConfidenceFilter, ppCfg.standardMinAreaPx, ppCfg.smallMinAreaPx, ...
    ppCfg.strongPeakRatio, ppCfg.minMeanRatio, ppCfg.useShapeControl, ...
    height(t), height(def), height(norm), ...
    TP, FP, FN, TN, microPrecision, microRecall, microF1, microIoU, macroF1, macroIoU, ...
    nnz(def.hasOverlap1Px), nnz(def.iouGe001), nnz(def.iouGe010), nnz(def.iouGe050), ...
    smallHitCount, smallIoU10Count, recoveredSixCount, ...
    sum(def.gtCompCount), sum(def.matchedGtRegions1to1), safeDiv(sum(def.matchedGtRegions1to1), sum(def.gtCompCount)), ...
    sum(t.unmatchedPredRegions), normalAlarmCount, safeDiv(100 * normalAlarmCount, height(norm)), ...
    normalFpPixelRatePct, mean(norm.predictedPx, 'omitnan'), ...
    mean(def.absAreaErrorPx, 'omitnan'), median(def.absAreaErrorPx, 'omitnan'), ...
    mean(def.signedAreaErrorPx, 'omitnan'), nnz(def.within25Pct), ...
    sum(def.excludedGtPx), nnz(def.imageCompletelyErased), sum(def.gtCompCompletelyErased), ...
    sum(t.rawTP), sum(t.rawFP), sum(t.removedTP), sum(t.removedFP), sum(t.addedTP), sum(t.addedFP), ...
    nnz(def.lostImageAfterPP), sum(def.lostRegionsAfterPP), ...
    sum(t.hysteresisAddedPx), sum(t.hysteresisRetainedRawPx), ...
    sum(t.smallComponentsRetained), sum(t.componentsRejected), ...
    mean(t.postprocRuntimeSec, 'omitnan'), sum(t.postprocRuntimeSec), ...
    'VariableNames', {'configId','baseConfig','experimentGroup','evalSubset', ...
    'openingRadiusPx','closingRadiusPx','minAreaPx', ...
    'useHysteresis','highMultiplier','lowMultiplier', ...
    'useConfidenceFilter','standardMinAreaPx','smallMinAreaPx', ...
    'strongPeakRatio','minMeanRatio','useShapeControl', ...
    'imageCount','defectiveCount','normalCount', ...
    'TP','FP','FN','TN','microPrecision','microRecall','microF1','microIoU','macroF1','macroIoU', ...
    'hit1PxCount','iouGe001Count','iouGe010Count','iouGe050Count', ...
    'smallHitCount','smallIoU10Count','recoveredSixLostCount', ...
    'totalGtComponents','matchedGtRegions1to1','regionRecall1to1', ...
    'unmatchedPredRegions','normalAlarmCount','normalAlarmRatePct', ...
    'normalFpPixelRatePct','normalMeanPredAreaPx', ...
    'defectiveAreaMAE','defectiveAreaMedianAE','defectiveMeanSignedAreaError','within25Count', ...
    'excludedGtPx','erasedImagesCount','erasedComponentsCount', ...
    'rawTP','rawFP','removedTP','removedFP','addedTP','addedFP', ...
    'lostImagesAfterPP','lostRegionsAfterPP', ...
    'hysteresisAddedPx','hysteresisRetainedRawPx', ...
    'smallComponentsRetained','componentsRejected', ...
    'meanPostprocRuntimeSec','totalPostprocRuntimeSec'});
end

function bestCfg = pickBestCandidate(screenTbl, screenList, allowedGroups, maxNormalAlarms)
%PICKBESTCANDIDATE Apply transparent multi-criteria policy (Section 21).

idxGroup = find(ismember(screenTbl.experimentGroup, allowedGroups));
subTbl = screenTbl(idxGroup, :);
eligLocal = find(subTbl.normalAlarmCount <= maxNormalAlarms);
if isempty(eligLocal)
    % If none meet <= maxNormalAlarms, pick lowest alarm count first, then best score.
    minAlarm = min(subTbl.normalAlarmCount);
    eligLocal = find(subTbl.normalAlarmCount <= minAlarm + 1);
end
subElig = subTbl(eligLocal, :);
scores = computeCompositeScore(subElig);
[~, bestRel] = max(scores);
chosenIdx = idxGroup(eligLocal(bestRel));
bestCfg = screenList{chosenIdx};
end

function score = computeCompositeScore(t)
%COMPUTECOMPOSITESCORE Multi-criteria score balancing localization, recovery, and alarms.
% Uses IoU>=0.10, IoU>=0.50, macro IoU, 1-to-1 region recall, micro F1,
% small-defect recovery, and penalizes normal alarms and excess unmatched FPs.

score = 2.0 * (t.iouGe010Count / 63) + ...
        2.0 * (t.iouGe050Count / 63) + ...
        2.0 * t.macroIoU + ...
        1.5 * t.regionRecall1to1 + ...
        1.0 * t.microF1 + ...
        1.0 * (t.smallHitCount / 10) + ...
        0.5 * (t.recoveredSixLostCount / 6) - ...
        0.25 * t.normalAlarmCount - ...
        0.0001 * t.unmatchedPredRegions;
end

function repro = buildStep1ReproductionTable(sumB0, sumD0, step1Summary)
%BUILDSTEP1REPRODUCTIONTABLE Verify Step 2 P0 matches Step 1 B and D exactly.

s1B = step1Summary(step1Summary.configId == "improved_B_newROI", :);
s1D = step1Summary(step1Summary.configId == "improved_D_combined", :);

repro = table( ...
    ["improved_B_newROI"; "improved_D_combined"], ...
    [sumB0.TP; sumD0.TP], [s1B.TP; s1D.TP], ...
    [sumB0.FP; sumD0.FP], [s1B.FP; s1D.FP], ...
    [sumB0.microF1; sumD0.microF1], [s1B.microF1; s1D.microF1], ...
    [sumB0.hit1PxCount; sumD0.hit1PxCount], [s1B.hit1PxCount; s1D.hit1PxCount], ...
    [sumB0.iouGe010Count; sumD0.iouGe010Count], [s1B.iouGe010Count; s1D.iouGe010Count], ...
    [sumB0.iouGe050Count; sumD0.iouGe050Count], [s1B.iouGe050Count; s1D.iouGe050Count], ...
    [sumB0.normalAlarmCount; sumD0.normalAlarmCount], [s1B.normalAlarmCount; s1D.normalAlarmCount], ...
    [sumB0.excludedGtPx; sumD0.excludedGtPx], [s1B.excludedGtPx; s1D.excludedGtPx], ...
    [abs(sumB0.microF1 - s1B.microF1); abs(sumD0.microF1 - s1D.microF1)], ...
    'VariableNames', {'step1ConfigId','reproTP','step1TP','reproFP','step1FP', ...
    'reproMicroF1','step1MicroF1','reproHit1Px','step1Hit1Px', ...
    'reproIoU10','step1IoU10','reproIoU50','step1IoU50', ...
    'reproNormalAlarms','step1NormalAlarms','reproExcludedGtPx','step1ExcludedGtPx','absF1Diff'});
end

function outTbl = buildStratifiedStep2(subTable, groupColName)
%BUILDSTRATIFIEDSTEP2 Aggregate shortlisted configs by fabric, defect code, or size.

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
        def = gRows(gRows.is_defective, :);
        norm = gRows(~gRows.is_defective, :);
        TP = sum(gRows.TP); FP = sum(gRows.FP); FN = sum(gRows.FN);
        blocks{idx} = table(gRows.configId(1), gRows.baseConfig(1), groups(g), ...
            height(gRows), height(def), height(norm), ...
            TP, FP, FN, safeDiv(2 * TP, 2 * TP + FP + FN), safeDiv(TP, TP + FP + FN), ...
            mean(def.f1, 'omitnan'), mean(def.iou, 'omitnan'), ...
            nnz(def.hasOverlap1Px), nnz(def.iouGe010), nnz(def.iouGe050), ...
            sum(def.matchedGtRegions1to1), sum(def.gtCompCount), ...
            nnz(norm.normalAlarm), mean(def.absAreaErrorPx, 'omitnan'), ...
            median(def.absAreaErrorPx, 'omitnan'), nnz(def.within25Pct), sum(def.excludedGtPx), ...
            'VariableNames', {'configId','baseConfig',groupColName, ...
            'imageCount','defectiveCount','normalCount', ...
            'TP','FP','FN','microF1','microIoU','macroF1','macroIoU', ...
            'hit1PxCount','iouGe010Count','iouGe050Count', ...
            'matchedGtRegions1to1','totalGtComponents', ...
            'normalAlarmCount','defectiveAreaMAE','defectiveAreaMedianAE', ...
            'within25Count','excludedGtPx'});
    end
end
outTbl = vertcat(blocks{1:idx});
end

function pp = tagGroup(pp, grp)
pp.experimentGroup = string(grp);
end

function cat = classifySizeStep2(gtPx, isDefective)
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

function val = safeDiv(num, denom)
if denom > 0
    val = num / denom;
else
    val = NaN;
end
end
