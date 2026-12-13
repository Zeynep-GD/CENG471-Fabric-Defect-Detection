function out = runStep3Ablation(runFigures, stageMode, forceRecomputeGabor)
%RUNSTEP3ABLATION Execute isolated Step 3 classical detector experiments (E00-E10).
% Strictly uses the verified development split (56 normal calibration, 91
% evaluation = 28 normal + 63 defective). Held-out test files are never
% accessed. Production, Step 1, and Step 2 files remain untouched.
%
% Inputs:
%   runFigures          - Logical scalar (default true). Generates 11 PNGs.
%   stageMode           - "full" (default), "e00_e06", or "e07_only".
%   forceRecomputeGabor - Logical scalar (default false). If false and the
%                         exact seed-42 E07 Gabor cache exists, reuses it to
%                         avoid ~11 min of identical imgaborfilt passes.

if nargin < 1 || isempty(runFigures)
    runFigures = true;
end
if nargin < 2 || isempty(stageMode)
    stageMode = "full";
end
if nargin < 3 || isempty(forceRecomputeGabor)
    forceRecomputeGabor = false;
end
stageMode = string(stageMode);

step3Dir = fileparts(mfilename('fullpath'));
repoRoot = fileparts(fileparts(step3Dir));

originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath( ...
    fullfile(repoRoot, 'config'), ...
    fullfile(repoRoot, 'src'), ...
    fullfile(repoRoot, 'experiments'), ...
    fullfile(repoRoot, 'experiments', 'step1_roi_ablation'), ...
    fullfile(repoRoot, 'experiments', 'step2_postprocessing'), ...
    step3Dir);

metricsDir = fullfile(repoRoot, 'results', 'metrics', 'step3_detector_improvement');
figuresDir = fullfile(repoRoot, 'results', 'figures', 'step3_detector_improvement');
calDir = fullfile(repoRoot, 'results', 'calibration', 'step3_detector_improvement');
ensureDir(metricsDir);
ensureDir(figuresDir);
ensureDir(calDir);

cfg = defaultConfig();
roiCfg = defaultStep1ROIConfig();
s3Cfg = defaultStep3Config();
s3MaxCfg = s3Cfg;
s3MaxCfg.calibration.quantile = 1.0;
ppFixed = s3Cfg.fixedPostprocessing;

fprintf('=== Step 3: Classical Detector Improvement & Fabric Texture Suppression ===\n');
fprintf('Mode: %s | Loading verified seed-42 dev split...\n', stageMode);
[calTbl, evalTbl, devAll] = loadDevSplitStep1(repoRoot);

% Preload preprocessed images and frozen Step 1 ROIs once for speed & consistency.
fprintf('Precomputing preprocessed images and frozen Step 1 ROIs (56 cal, 91 eval)...\n');
tPre = tic;
calCache = buildImageCache(calTbl, repoRoot, cfg, roiCfg, false);
evalCache = buildImageCache(evalTbl, repoRoot, cfg, roiCfg, true);
fprintf('  Preload + Step 1 ROI completed in %.2f s.\n', toc(tPre));

step1RefPath = fullfile(repoRoot, 'results', 'calibration', 'step1_roi_ablation', 'step1_references.mat');
assert(isfile(step1RefPath), 'runStep3Ablation:MissingStep1Ref', ...
    'Saved Step 1 references not found at %s.', step1RefPath);
s1 = load(step1RefPath);

revPath = fullfile(repoRoot, 'results', 'calibration', 'gaborReference_revised.mat');
assert(isfile(revPath), 'runStep3Ablation:MissingRevisedGabor', 'Missing %s.', revPath);
revS = load(revPath);
assert(isequal(sort(string(revS.calibrationIds)), sort(calTbl.image_id)), ...
    'runStep3Ablation:RevisedGaborSplitMismatch', ...
    'gaborReference_revised.mat calibrationIds do not match seed-42 dev calibration.');

e07CachePath = fullfile(calDir, 'e07_gabor_results.mat');

if stageMode == "e07_only"
    [res_G1, res_G2, e07Res, e07Cal, e07Refs] = computeAllGaborExperiments( ...
        calCache, evalCache, cfg, s1.refsByConfig.gabor_A, revS, ppFixed, s3Cfg);
    save(e07CachePath, 'res_G1', 'res_G2', 'e07Res', 'e07Cal', 'e07Refs');
    fprintf('Saved E07 Gabor cache to %s\n', e07CachePath);
    out = struct('G1', res_G1, 'G2', res_G2, 'e07Res', {e07Res});
    return;
end

% Fit fabric-specific 2D Fourier weave models strictly on the 56 calibration normals.
fprintf('Fitting fabric-specific 2D Fourier weave models (56 cal normals)...\n');
tFourFit = tic;
fourierModels = fitAllFabricFourierModels(calCache, s3Cfg.fourier);
fourierFitSec = toc(tFourFit);
calCache = attachFourierCache(calCache, fourierModels, s3Cfg.fourier);
evalCache = attachFourierCache(evalCache, fourierModels, s3Cfg.fourier);
fprintf('  Fourier weave modeling + decomposition completed in %.2f s.\n', fourierFitSec);

% Accumulators across all experiments.
allSummary = {};
allPerImage = {};
allCalStats = {};
refRepRows = {};
detAblationRows = {};
ppCompRows = {};
storedRefs = struct();
storedSpecs = struct();

% =========================================================================
% E00: Reference Reproduction (Step 2 D_P1, D_P4b, B_P1 + Original & P04-R Gabor)
% =========================================================================
fprintf('\n--- E00: Reference Reproduction ---\n');
ppD_P4b = makeP4bPostprocessing();
refDMap = step1RefsToFabricMap(s1.refsByConfig.improved_D);
refBMap = step1RefsToFabricMap(s1.refsByConfig.improved_B);
origDoGSpec = struct('name', "DoG_2_8_Orig", 'family', "dog_single", 'sigmaSmall', 2.0, 'sigmaLarge', 8.0);

res_DP1 = evaluateStep3Candidate("Ref_D_P1", "E00", origDoGSpec, evalCache, refDMap, ppFixed, s3Cfg, 0);
res_DP4b = evaluateStep3Candidate("Ref_D_P4b", "E00", origDoGSpec, evalCache, refDMap, ppD_P4b, s3Cfg, 0);
res_BP1 = evaluateStep3Candidate("Ref_B_P1", "E00", origDoGSpec, evalCache, refBMap, ppFixed, s3Cfg, 0);

e00List = {res_DP1, res_DP4b, res_BP1};

% Load or compute E00/E07 Gabor experiments.
e07Res = {};
e07Cal = {};
e07Refs = struct();
if stageMode ~= "e00_e06"
    if ~forceRecomputeGabor && isfile(e07CachePath)
        fprintf('  Loading verified seed-42 E00/E07 Gabor cache from %s\n', e07CachePath);
        gc = load(e07CachePath);
        res_G1 = gc.res_G1;
        res_G2 = gc.res_G2;
        e07Res = gc.e07Res;
        e07Cal = gc.e07Cal;
        e07Refs = gc.e07Refs;
    else
        [res_G1, res_G2, e07Res, e07Cal, e07Refs] = computeAllGaborExperiments( ...
            calCache, evalCache, cfg, s1.refsByConfig.gabor_A, revS, ppFixed, s3Cfg);
        save(e07CachePath, 'res_G1', 'res_G2', 'e07Res', 'e07Cal', 'e07Refs');
    end
    e00List = {res_DP1, res_DP4b, res_BP1, res_G1, res_G2};
end

for k = 1:numel(e00List)
    r = e00List{k};
    allSummary{end + 1} = r.summaryRow; %#ok<AGROW>
    allPerImage{end + 1} = r.perImageTable; %#ok<AGROW>
    refRepRows{end + 1} = r.summaryRow; %#ok<AGROW>
    printSummaryLine(r.summaryRow);
end

% =========================================================================
% E01: Independent DoG Scale Comparison (Step 3A)
% =========================================================================
fprintf('\n--- E01: Independent DoG Scales ---\n');
for k = 1:size(s3Cfg.dogScales, 1)
    sName = s3Cfg.dogScaleNames(k);
    spec = struct('name', sName, 'family', "dog_single", ...
        'sigmaSmall', s3Cfg.dogScales(k, 1), 'sigmaLarge', s3Cfg.dogScales(k, 2));
    [refMap, calTab, calSec] = calibrateStep3(spec, calCache, s3Cfg, fourierModels);
    res = evaluateStep3Candidate(sName, "E01", spec, evalCache, refMap, ppFixed, s3Cfg, calSec);
    [allSummary, allPerImage, allCalStats, detAblationRows, storedRefs, storedSpecs] = ...
        recordResult(res, calTab, refMap, spec, allSummary, allPerImage, allCalStats, detAblationRows, storedRefs, storedSpecs);
    printSummaryLine(res.summaryRow);
end

% Spatial-scale-matched q=1.0 control for coarse DoG [4, 12] (avoids q=0.9999 coarse false alarms).
specD4Max = struct('name', "DoG_4_12_MaxCal", 'family', "dog_single", 'sigmaSmall', 4.0, 'sigmaLarge', 12.0);
[refD4Max, calD4Max, calSecD4Max] = calibrateStep3(specD4Max, calCache, s3MaxCfg, fourierModels);
resD4Max = evaluateStep3Candidate(specD4Max.name, "E01", specD4Max, evalCache, refD4Max, ppFixed, s3MaxCfg, calSecD4Max);
[allSummary, allPerImage, allCalStats, detAblationRows, storedRefs, storedSpecs] = ...
    recordResult(resD4Max, calD4Max, refD4Max, specD4Max, allSummary, allPerImage, allCalStats, detAblationRows, storedRefs, storedSpecs);
printSummaryLine(resD4Max.summaryRow);

% =========================================================================
% E02: Limited Multi-Scale DoG Fusion (Step 3A)
% =========================================================================
fprintf('\n--- E02: Multi-Scale DoG Fusion ---\n');
msSpecs = { ...
    struct('name', "MS_DoG_1_3_plus_2_8_Max", 'family', "dog_multiscale", ...
        'scales', [1.0, 3.0; 2.0, 8.0], 'fusionMode', "max"), ...
    struct('name', "MS_DoG_1_3_plus_2_8_RMS", 'family', "dog_multiscale", ...
        'scales', [1.0, 3.0; 2.0, 8.0], 'fusionMode', "rms"), ...
    struct('name', "MS_DoG_1_3_2_8_4_12_Max", 'family', "dog_multiscale", ...
        'scales', [1.0, 3.0; 2.0, 8.0; 4.0, 12.0], 'fusionMode', "max"), ...
    struct('name', "MS_DoG_0p7_2_plus_2_8_Max", 'family', "dog_multiscale", ...
        'scales', [0.7, 2.0; 2.0, 8.0], 'fusionMode', "max")};

for k = 1:numel(msSpecs)
    spec = msSpecs{k};
    [refMap, calTab, calSec] = calibrateStep3(spec, calCache, s3Cfg, fourierModels);
    res = evaluateStep3Candidate(spec.name, "E02", spec, evalCache, refMap, ppFixed, s3Cfg, calSec);
    [allSummary, allPerImage, allCalStats, detAblationRows, storedRefs, storedSpecs] = ...
        recordResult(res, calTab, refMap, spec, allSummary, allPerImage, allCalStats, detAblationRows, storedRefs, storedSpecs);
    printSummaryLine(res.summaryRow);
end

% =========================================================================
% E03 & E04: Fourier Weave Suppression & Residual vs. Raw Comparison (Step 3B)
% =========================================================================
fprintf('\n--- E03/E04: Fourier Weave Suppression ---\n');
fourierSpecs = { ...
    struct('name', "F1_Fourier_ResMag", 'family', "fourier_residual_mag", 'smoothSigmaPx', 0, 'group', "E03"), ...
    struct('name', "F2_Fourier_ResSmooth1", 'family', "fourier_residual_mag", 'smoothSigmaPx', 1.0, 'group', "E03"), ...
    struct('name', "F2b_Fourier_ResSmooth1p5", 'family', "fourier_residual_mag", 'smoothSigmaPx', 1.5, 'group', "E03"), ...
    struct('name', "F3_Fourier_DoG_1_3", 'family', "fourier_dog", 'sigmaSmall', 1.0, 'sigmaLarge', 3.0, 'group', "E04"), ...
    struct('name', "F4_Fourier_DoG_2_8", 'family', "fourier_dog", 'sigmaSmall', 2.0, 'sigmaLarge', 8.0, 'group', "E04")};

for k = 1:numel(fourierSpecs)
    spec = fourierSpecs{k};
    [refMap, calTab, calSec] = calibrateStep3(spec, calCache, s3Cfg, fourierModels);
    res = evaluateStep3Candidate(spec.name, spec.group, spec, evalCache, refMap, ppFixed, s3Cfg, calSec + fourierFitSec);
    [allSummary, allPerImage, allCalStats, detAblationRows, storedRefs, storedSpecs] = ...
        recordResult(res, calTab, refMap, spec, allSummary, allPerImage, allCalStats, detAblationRows, storedRefs, storedSpecs);
    printSummaryLine(res.summaryRow);
end

% =========================================================================
% E05: Directional Elongated Gaussian DoG Filtering (Step 3C-1)
% =========================================================================
fprintf('\n--- E05: Directional Filtering (H, V, Fused H+V) ---\n');
dirSpecs = { ...
    struct('name', "Dir_Horiz_DoG", 'family', "directional_dog", 'direction', "horizontal"), ...
    struct('name', "Dir_Vert_DoG", 'family', "directional_dog", 'direction', "vertical"), ...
    struct('name', "Dir_Fused_HV_DoG", 'family', "directional_dog", 'direction', "fused_hv")};

for k = 1:numel(dirSpecs)
    spec = dirSpecs{k};
    [refMap, calTab, calSec] = calibrateStep3(spec, calCache, s3Cfg, fourierModels);
    res = evaluateStep3Candidate(spec.name, "E05", spec, evalCache, refMap, ppFixed, s3Cfg, calSec);
    [allSummary, allPerImage, allCalStats, detAblationRows, storedRefs, storedSpecs] = ...
        recordResult(res, calTab, refMap, spec, allSummary, allPerImage, allCalStats, detAblationRows, storedRefs, storedSpecs);
    printSummaryLine(res.summaryRow);
end

% =========================================================================
% E06: Regional Texture Disruption (Step 3C-2)
% =========================================================================
fprintf('\n--- E06: Regional Texture Disruption ---\n');
regSpecs = { ...
    struct('name', "Reg_LocalStd_W16", 'family', "regional_local_std", 'windowSizePx', 16, 'imageNormalize', false, 'useMaxCal', false), ...
    struct('name', "Reg_LocalStd_W32", 'family', "regional_local_std", 'windowSizePx', 32, 'imageNormalize', false, 'useMaxCal', false), ...
    struct('name', "Reg_LocalStd_W64", 'family', "regional_local_std", 'windowSizePx', 64, 'imageNormalize', false, 'useMaxCal', false), ...
    struct('name', "Reg_LocalStd_ImgNorm_W32", 'family', "regional_local_std", 'windowSizePx', 32, 'imageNormalize', true, 'useMaxCal', false), ...
    struct('name', "Reg_PeriodicEnergy_W16", 'family', "regional_periodic_energy", 'windowSizePx', 16, 'imageNormalize', false, 'useMaxCal', false), ...
    struct('name', "Reg_PeriodicEnergy_W32", 'family', "regional_periodic_energy", 'windowSizePx', 32, 'imageNormalize', false, 'useMaxCal', false), ...
    struct('name', "Reg_PeriodicEnergy_W64", 'family', "regional_periodic_energy", 'windowSizePx', 64, 'imageNormalize', false, 'useMaxCal', false), ...
    struct('name', "Reg_PeriodicEnergy_ImgNorm_W32", 'family', "regional_periodic_energy", 'windowSizePx', 32, 'imageNormalize', true, 'useMaxCal', false), ...
    struct('name', "Reg_PeriodicEnergy_ImgNorm_W32_MaxCal", 'family', "regional_periodic_energy", 'windowSizePx', 32, 'imageNormalize', true, 'useMaxCal', true)};

for k = 1:numel(regSpecs)
    spec = regSpecs{k};
    useCfg = s3Cfg;
    if spec.useMaxCal
        useCfg = s3MaxCfg;
    end
    [refMap, calTab, calSec] = calibrateStep3(spec, calCache, useCfg, fourierModels);
    res = evaluateStep3Candidate(spec.name, "E06", spec, evalCache, refMap, ppFixed, useCfg, calSec);
    [allSummary, allPerImage, allCalStats, detAblationRows, storedRefs, storedSpecs] = ...
        recordResult(res, calTab, refMap, spec, allSummary, allPerImage, allCalStats, detAblationRows, storedRefs, storedSpecs);
    printSummaryLine(res.summaryRow);
end

if stageMode == "e00_e06"
    summaryTbl = vertcat(allSummary{:});
    perImgTbl = vertcat(allPerImage{:});
    writetable(summaryTbl, fullfile(metricsDir, 'e00_e06_screening_summary.csv'));
    writetable(perImgTbl, fullfile(metricsDir, 'e00_e06_screening_per_image.csv'));
    out = struct('summary', summaryTbl, 'perImage', perImgTbl, 'fourierModels', fourierModels);
    return;
end

% =========================================================================
% E07: Record Contrast-Normalized Gabor Results (Step 3D)
% =========================================================================
fprintf('\n--- E07: Contrast-Normalized Gabor Investigation ---\n');
gaborGroups = buildE07GaborGroups();
flatGaborSpecs = {};
for g = 1:numel(gaborGroups)
    for k = 1:numel(gaborGroups{g}.specs)
        flatGaborSpecs{end + 1} = gaborGroups{g}.specs{k}; %#ok<AGROW>
    end
end
for k = 1:numel(e07Res)
    spec = flatGaborSpecs{k};
    res = e07Res{k};
    calTab = e07Cal{k};
    refMap = e07Refs.(char(spec.name));
    [allSummary, allPerImage, allCalStats, detAblationRows, storedRefs, storedSpecs] = ...
        recordResult(res, calTab, refMap, spec, allSummary, allPerImage, allCalStats, detAblationRows, storedRefs, storedSpecs);
    printSummaryLine(res.summaryRow);
end

% =========================================================================
% E08: Limited Combination of Complementary Successful Detector Cues
% Strictly combines at most 2 genuinely complementary cues and recalibrates
% the fused score on the 56 normal calibration images.
% =========================================================================
fprintf('\n--- E08: Limited Complementary 2-Cue Combinations ---\n');
e08Configs = { ...
    struct('name', "E08_F2_plus_DoG28_Max", 'family', "cue_fusion", 'fusionMode', "max", ...
        'cues', {{storedSpecs.F2_Fourier_ResSmooth1, storedSpecs.DoG_2_8_Orig}}, ...
        'subRefs', {{storedRefs.F2_Fourier_ResSmooth1, storedRefs.DoG_2_8_Orig}}), ...
    struct('name', "E08_F2_plus_DoG28_RMS", 'family', "cue_fusion", 'fusionMode', "rms", ...
        'cues', {{storedSpecs.F2_Fourier_ResSmooth1, storedSpecs.DoG_2_8_Orig}}, ...
        'subRefs', {{storedRefs.F2_Fourier_ResSmooth1, storedRefs.DoG_2_8_Orig}}), ...
    struct('name', "E08_F2b_plus_DoG28_RMS", 'family', "cue_fusion", 'fusionMode', "rms", ...
        'cues', {{storedSpecs.F2b_Fourier_ResSmooth1p5, storedSpecs.DoG_2_8_Orig}}, ...
        'subRefs', {{storedRefs.F2b_Fourier_ResSmooth1p5, storedRefs.DoG_2_8_Orig}}), ...
    struct('name', "E08_DoG28_plus_DoG412Max_Max", 'family', "cue_fusion", 'fusionMode', "max", ...
        'cues', {{storedSpecs.DoG_2_8_Orig, storedSpecs.DoG_4_12_MaxCal}}, ...
        'subRefs', {{storedRefs.DoG_2_8_Orig, storedRefs.DoG_4_12_MaxCal}}), ...
    struct('name', "E08_F2b_plus_DoG412Max_Max", 'family', "cue_fusion", 'fusionMode', "max", ...
        'cues', {{storedSpecs.F2b_Fourier_ResSmooth1p5, storedSpecs.DoG_4_12_MaxCal}}, ...
        'subRefs', {{storedRefs.F2b_Fourier_ResSmooth1p5, storedRefs.DoG_4_12_MaxCal}})};

for k = 1:numel(e08Configs)
    ec = e08Configs{k};
    spec = struct('name', ec.name, 'family', ec.family, 'fusionMode', ec.fusionMode, 'cues', {ec.cues});
    [refMap, calTab, calSec] = calibrateStep3(spec, calCache, s3Cfg, fourierModels, ec.subRefs);
    res = evaluateStep3Candidate(spec.name, "E08", spec, evalCache, refMap, ppFixed, s3Cfg, calSec);
    [allSummary, allPerImage, allCalStats, detAblationRows, storedRefs, storedSpecs] = ...
        recordResult(res, calTab, refMap, spec, allSummary, allPerImage, allCalStats, detAblationRows, storedRefs, storedSpecs);
    printSummaryLine(res.summaryRow);
end

% =========================================================================
% E09: Secondary Postprocessing Comparison on Top Detector Candidates
% Reuses Step 2 postprocessing policies (D_P1, P4b, Min10, ConfC8) cleanly.
% =========================================================================
fprintf('\n--- E09: Postprocessing Comparison on Shortlisted Detectors ---\n');
ppControls = buildE09PostprocessingControls(ppFixed, ppD_P4b);

% Evaluate E09 on the 3 strongest distinct detector candidates:
%   1) Best Fourier weave-suppressed single detector (F2 or F2b)
%   2) Best E08 2-cue fusion detector
%   3) Best Fourier + DoG RMS agreement detector (F2+DoG28 RMS or F2b+DoG28 RMS)
detSummarySoFar = vertcat(detAblationRows{:});
bestFourName = pickBestByGroup(detSummarySoFar, ["F2_Fourier_ResSmooth1", "F2b_Fourier_ResSmooth1p5"]);
bestE08MaxName = pickBestByGroup(detSummarySoFar, ["E08_F2_plus_DoG28_Max", "E08_DoG28_plus_DoG412Max_Max", "E08_F2b_plus_DoG412Max_Max"]);
bestE08RmsName = pickBestByGroup(detSummarySoFar, ["E08_F2_plus_DoG28_RMS", "E08_F2b_plus_DoG28_RMS"]);
e09DetectorNames = unique([bestFourName; bestE08MaxName; bestE08RmsName], 'stable');

e09ResultsMap = struct();
for dIdx = 1:numel(e09DetectorNames)
    dName = e09DetectorNames(dIdx);
    spec = storedSpecs.(char(dName));
    refMap = storedRefs.(char(dName));
    for pIdx = 1:numel(ppControls)
        ppC = ppControls{pIdx};
        expLbl = "E09_" + dName + "__" + ppC.shortTag;
        res = evaluateStep3Candidate(expLbl, "E09", spec, evalCache, refMap, ppC.ppCfg, s3Cfg, 0);
        allSummary{end + 1} = res.summaryRow; %#ok<AGROW>
        allPerImage{end + 1} = res.perImageTable; %#ok<AGROW>
        ppCompRows{end + 1} = res.summaryRow; %#ok<AGROW>
        e09ResultsMap.(char(expLbl)) = struct('label', expLbl, 'detName', dName, ...
            'spec', spec, 'ref', refMap, 'ppCfg', ppC.ppCfg, 'summaryRow', res.summaryRow);
        printSummaryLine(res.summaryRow);
    end
end

% =========================================================================
% Select Final Step 3 Shortlist Using Pre-Documented Multi-Criteria Policy
% =========================================================================
summaryTbl = vertcat(allSummary{:});
perImgTbl = vertcat(allPerImage{:});
calStatsTbl = vertcat(allCalStats{:});
refRepTbl = vertcat(refRepRows{:});
detAblationTbl = vertcat(detAblationRows{:});
ppCompTbl = vertcat(ppCompRows{:});

[bestBalInfo, bestHSInfo, bestSimpleInfo] = selectStep3Winners( ...
    summaryTbl, storedSpecs, storedRefs, e09ResultsMap, ppFixed, s3Cfg.selection);

fprintf('\n=== Step 3 Automated Shortlist (Pre-Documented Policy) ===\n');
fprintf('  Strongest Balanced (NA <= 3): %s\n', bestBalInfo.label);
fprintf('  High-Sensitivity Alt (NA <= 6): %s\n', bestHSInfo.label);
fprintf('  Simplest Competitive Single: %s\n', bestSimpleInfo.label);

% =========================================================================
% E10: Multi-Seed Calibration Stability Check (Dev Seeds 7, 19, 42, 71, 101)
% Strictly dev-only (147 images), disjoint cal (56) / eval (91) per seed.
% =========================================================================
fprintf('\n--- E10: Multi-Seed Dev Calibration Stability (%s) ---\n', ...
    strjoin(string(s3Cfg.robustnessSeeds), ', '));
robCandidates = { ...
    struct('label', "Ref_D_P1", 'spec', origDoGSpec, 'ppCfg', ppFixed, 'useMaxCal', false), ...
    struct('label', bestBalInfo.label, 'spec', bestBalInfo.spec, 'ppCfg', bestBalInfo.ppCfg, 'useMaxCal', false)};
if bestHSInfo.label ~= bestBalInfo.label
    robCandidates{end + 1} = struct('label', bestHSInfo.label, 'spec', bestHSInfo.spec, ...
        'ppCfg', bestHSInfo.ppCfg, 'useMaxCal', false);
end
if bestSimpleInfo.label ~= bestBalInfo.label && bestSimpleInfo.label ~= bestHSInfo.label
    robCandidates{end + 1} = struct('label', bestSimpleInfo.label, 'spec', bestSimpleInfo.spec, ...
        'ppCfg', bestSimpleInfo.ppCfg, 'useMaxCal', false);
end
robustnessTbl = runMultiSeedRobustness(devAll, repoRoot, cfg, roiCfg, s3Cfg, s3MaxCfg, robCandidates);

% =========================================================================
% Write All 15 CSV Reports & Save Shortlisted Calibration Artifact
% =========================================================================
shortlistNames = unique([ ...
    "Ref_D_P1"; "Ref_D_P4b"; "Ref_B_P1"; ...
    "G1_Gabor_Original"; "G2_Gabor_P04R_Revised"; ...
    "G5_Gabor_GlobalContrastNorm"; "G6_Gabor_LocalContrastNorm"; ...
    "DoG_1_3"; "DoG_4_12_MaxCal"; "MS_DoG_1_3_plus_2_8_RMS"; ...
    "F2_Fourier_ResSmooth1"; "F2b_Fourier_ResSmooth1p5"; "F4_Fourier_DoG_2_8"; ...
    "Dir_Fused_HV_DoG"; "Reg_PeriodicEnergy_ImgNorm_W32"; ...
    bestBalInfo.label; bestHSInfo.label; bestSimpleInfo.label], 'stable');

shortlistTbl = writeStep3Reports(metricsDir, refRepTbl, summaryTbl, perImgTbl, ...
    calStatsTbl, detAblationTbl, ppCompTbl, robustnessTbl, shortlistNames);

% Save shortlisted calibration references & configs for zero-search reproduction.
shortlistBundle = struct( ...
    'bestBalanced', bestBalInfo, ...
    'bestHighSensitivity', bestHSInfo, ...
    'bestSimplest', bestSimpleInfo, ...
    'fourierModels', fourierModels, ...
    's3Cfg', s3Cfg, ...
    'roiCfg', roiCfg, ...
    'seed', s3Cfg.primarySeed);
save(fullfile(calDir, 'step3_shortlist_references.mat'), '-struct', 'shortlistBundle');
fprintf('\nSaved 15 CSV reports to %s\n', metricsDir);
fprintf('Saved shortlist calibration bundle to %s\n', fullfile(calDir, 'step3_shortlist_references.mat'));

% =========================================================================
% Generate Diagnostic Figures (Section 22)
% =========================================================================
figPaths = strings(0, 1);
if runFigures
    fprintf('\nGenerating Step 3 diagnostic figures...\n');
    figPaths = generateStep3Figures(evalCache, fourierModels, storedRefs, storedSpecs, ...
        summaryTbl, s3Cfg, figuresDir, cfg, revS.selectedCfg, ...
        s1.refsByConfig.gabor_A, revS.gaborReference, bestBalInfo, bestHSInfo);
    fprintf('  Generated %d diagnostic figures in %s\n', numel(figPaths), figuresDir);
end

out = struct( ...
    'summary', summaryTbl, ...
    'shortlist', shortlistTbl, ...
    'robustness', robustnessTbl, ...
    'bestBalanced', bestBalInfo, ...
    'bestHighSensitivity', bestHSInfo, ...
    'bestSimplest', bestSimpleInfo, ...
    'figPaths', figPaths);
fprintf('\n=== Step 3 Complete ===\n');
end

% =========================================================================
% Local Helpers
% =========================================================================
function [allSummary, allPerImage, allCalStats, detAblationRows, storedRefs, storedSpecs] = ...
    recordResult(res, calTab, refMap, spec, allSummary, allPerImage, allCalStats, detAblationRows, storedRefs, storedSpecs)
allSummary{end + 1} = res.summaryRow;
allPerImage{end + 1} = res.perImageTable;
allCalStats{end + 1} = calTab;
detAblationRows{end + 1} = res.summaryRow;
storedRefs.(char(spec.name)) = refMap;
storedSpecs.(char(spec.name)) = spec;
end

function ppD_P4b = makeP4bPostprocessing()
ppD_P4b = defaultStep2Config("D_P4b_Hyst125_085_O0_C2_Min20", "E00");
ppD_P4b.useHysteresis = true;
ppD_P4b.highMultiplier = 1.25;
ppD_P4b.lowMultiplier = 0.85;
ppD_P4b.openingRadiusPx = 0;
ppD_P4b.closingRadiusPx = 2;
ppD_P4b.minAreaPx = 20;
end

function controls = buildE09PostprocessingControls(ppFixed, ppP4b)
ppMin10 = ppFixed;
ppMin10.name = "Step3_O0_C0_Min10";
ppMin10.minAreaPx = 10;

ppConf = ppFixed;
ppConf.name = "Step2_C8_O0_C0_Std20_S10_P135_M118";
ppConf.useConfidenceFilter = true;
ppConf.standardMinAreaPx = 20;
ppConf.smallMinAreaPx = 10;
ppConf.strongPeakRatio = 1.35;
ppConf.minMeanRatio = 1.18;

controls = { ...
    struct('shortTag', "P1_Min20", 'ppCfg', ppFixed), ...
    struct('shortTag', "P4b_Hyst", 'ppCfg', ppP4b), ...
    struct('shortTag', "Min10", 'ppCfg', ppMin10), ...
    struct('shortTag', "ConfC8", 'ppCfg', ppConf)};
end

function bestName = pickBestByGroup(tbl, candidateNames)
sub = tbl(ismember(tbl.config, candidateNames), :);
scores = computeSelectionScore(sub);
[~, idx] = max(scores);
bestName = sub.config(idx);
end

function sc = computeSelectionScore(T)
%COMPUTESELECTIONSCORE Pre-documented multi-criteria ranking score (Section 20).
% Rewards IoU>=0.10, IoU>=0.50, Macro IoU, Micro F1, 1-to-1 matched regions,
% small-defect recovery, and low area error; penalizes normal alarms and
% unmatched FP components; disqualifies ROI-erased configurations.
sc = 2.0 * (T.iou_ge_010 / 63) + ...
     2.0 * (T.iou_ge_050 / 63) + ...
     2.5 * T.macro_iou + ...
     2.5 * T.micro_f1 + ...
     1.5 * (T.matched_gt_1to1 / 76) + ...
     1.0 * (T.small_overlap_1px / 10) + ...
     0.8 * (T.within_25pct / 63) - ...
     0.12 * T.normal_alarms - ...
     0.0005 * T.unmatched_pred_comp - ...
     0.00015 * min(T.area_mae_px, 10000);
sc(T.roi_erased_images > 0 | T.roi_erased_comp > 0) = -1e6;
end

function [bestBal, bestHS, bestSimple] = selectStep3Winners( ...
    summaryTbl, storedSpecs, storedRefs, e09Map, ppFixed, selCfg)
% Exclude E00 reference rows when choosing Step 3 candidates.
candMask = summaryTbl.experiment_group ~= "E00" & ...
    summaryTbl.roi_erased_images == 0 & summaryTbl.roi_erased_comp == 0;
cands = summaryTbl(candMask, :);
scores = computeSelectionScore(cands);

% 1. Strongest balanced candidate (normal alarms <= 3/28).
balIdx = find(cands.normal_alarms <= selCfg.maxPrimaryNormalAlarms);
if isempty(balIdx)
    [~, pick] = max(scores);
else
    [~, rel] = max(scores(balIdx));
    pick = balIdx(rel);
end
bestBal = resolveCandidateInfo(cands.config(pick), storedSpecs, storedRefs, e09Map, ppFixed, cands(pick, :));

% 2. High-sensitivity alternative (distinct from balanced winner, NA <= 6/28).
hsIdx = find(cands.normal_alarms <= selCfg.maxHighSensNormalAlarms & ...
    cands.config ~= bestBal.label);
hsScore = scores(hsIdx) + 1.5 * (cands.iou_ge_010(hsIdx) / 63) + ...
    1.5 * (cands.matched_gt_1to1(hsIdx) / 76) + ...
    1.2 * (cands.small_overlap_1px(hsIdx) / 10) + 0.08 * cands.normal_alarms(hsIdx);
[~, relHS] = max(hsScore);
pickHS = hsIdx(relHS);
bestHS = resolveCandidateInfo(cands.config(pickHS), storedSpecs, storedRefs, e09Map, ppFixed, cands(pickHS, :));

% 3. Simplest competitive single-detector candidate (no cue_fusion, NA <= 3).
isSingle = (cands.family ~= "cue_fusion") & (cands.family ~= "dog_multiscale") & ...
    (cands.normal_alarms <= selCfg.maxPrimaryNormalAlarms) & ...
    (cands.config ~= "DoG_2_8_Orig") & (cands.config ~= bestBal.label);
simIdx = find(isSingle);
if isempty(simIdx)
    bestSimple = bestBal;
else
    [~, relS] = max(scores(simIdx));
    pickS = simIdx(relS);
    bestSimple = resolveCandidateInfo(cands.config(pickS), storedSpecs, storedRefs, e09Map, ppFixed, cands(pickS, :));
end
end

function info = resolveCandidateInfo(cfgName, storedSpecs, storedRefs, e09Map, ppFixed, row)
key = char(cfgName);
if isfield(e09Map, key)
    e = e09Map.(key);
    info = struct('label', cfgName, 'shortName', shortenName(cfgName), ...
        'spec', e.spec, 'ref', e.ref, 'ppCfg', e.ppCfg, 'summaryRow', row);
else
    info = struct('label', cfgName, 'shortName', shortenName(cfgName), ...
        'spec', storedSpecs.(key), 'ref', storedRefs.(key), 'ppCfg', ppFixed, 'summaryRow', row);
end
end

function s = shortenName(lbl)
s = replace(string(lbl), ["E09_", "E08_", "_Fourier_Res", "__"], ["", "", "_F", " + "]);
end

function robTbl = runMultiSeedRobustness(devAll, repoRoot, cfg, roiCfg, s3Cfg, s3MaxCfg, candidates)
%RUNMULTISEEDROBUSTNESS Evaluate shortlisted candidates across 5 dev seeds.
% Strictly uses devAll (split == "dev", 147 images). Calibration and
% evaluation sets are verified disjoint for every seed.

assert(all(devAll.split == "dev"), 'runMultiSeedRobustness:NonDevRow', 'Non-dev row detected.');

% Preload all 147 dev images & Step 1 ROIs once (no repeated disk I/O).
allCache = buildImageCache(devAll, repoRoot, cfg, roiCfg, true);
allIds = [allCache.image_id];

rows = {};
for si = 1:numel(s3Cfg.robustnessSeeds)
    seed = s3Cfg.robustnessSeeds(si);
    [calT, evalT] = splitGaborDevelopment(devAll, seed);
    assert(height(calT) == 56 && height(evalT) == 91);
    assert(~any(calT.is_defective ~= 0));
    assert(~any(ismember(calT.image_id, evalT.image_id)));

    [~, calLoc] = ismember(calT.image_id, allIds);
    [~, evalLoc] = ismember(evalT.image_id, allIds);
    calSub = allCache(calLoc);
    evalSub = allCache(evalLoc);

    % Re-fit Fourier weave models strictly on THIS seed's 56 normal calibration images.
    fModels = fitAllFabricFourierModels(calSub, s3Cfg.fourier);
    calSub = attachFourierCache(calSub, fModels, s3Cfg.fourier);
    evalSub = attachFourierCache(evalSub, fModels, s3Cfg.fourier);

    for ci = 1:numel(candidates)
        cand = candidates{ci};
        useCfg = s3Cfg;
        if cand.useMaxCal || contains(string(cand.spec.name), "MaxCal")
            useCfg = s3MaxCfg;
        end
        [refMap, calSec] = calibrateCandidateForRobustness(cand.spec, calSub, useCfg, s3MaxCfg, fModels);
        res = evaluateStep3Candidate(cand.label, "E10", cand.spec, evalSub, refMap, cand.ppCfg, useCfg, calSec);
        r = res.summaryRow;
        rows{end + 1} = table( ...
            cand.label, seed, r.overlap_1px, r.iou_ge_010, r.iou_ge_050, ...
            r.matched_gt_1to1, r.micro_f1, r.macro_f1, r.macro_iou, ...
            r.normal_alarms, r.small_overlap_1px, r.area_mae_px, r.area_medae_px, ...
            r.within_25pct, r.roi_erased_images, ...
            'VariableNames', { ...
            'config', 'seed', 'overlap_1px', 'iou_ge_010', 'iou_ge_050', ...
            'matched_gt_1to1', 'micro_f1', 'macro_f1', 'macro_iou', ...
            'normal_alarms', 'small_overlap_1px', 'area_mae_px', 'area_medae_px', ...
            'within_25pct', 'roi_erased_images'}); %#ok<AGROW>
    end
    fprintf('  Completed robustness seed %d.\n', seed);
end
robTbl = vertcat(rows{:});
end

function [refMap, calSec] = calibrateCandidateForRobustness(spec, calSub, s3Cfg, s3MaxCfg, fModels)
if string(spec.family) == "cue_fusion"
    nC = numel(spec.cues);
    subRefs = cell(1, nC);
    totSec = 0;
    for c = 1:nC
        subSpec = spec.cues{c};
        subCfg = s3Cfg;
        if contains(string(subSpec.name), "MaxCal")
            subCfg = s3MaxCfg;
        end
        [subRefs{c}, ~, sSec] = calibrateStep3(subSpec, calSub, subCfg, fModels);
        totSec = totSec + sSec;
    end
    [refMap, ~, fSec] = calibrateStep3(spec, calSub, s3Cfg, fModels, subRefs);
    calSec = totSec + fSec;
else
    [refMap, ~, calSec] = calibrateStep3(spec, calSub, s3Cfg, fModels);
end
end

function [res_G1, res_G2, e07Res, e07Cal, e07Refs] = computeAllGaborExperiments( ...
    calCache, evalCache, cfg, gaborOrigRef, revS, ppFixed, s3Cfg)
res_G1 = evaluateStep3Candidate("G1_Gabor_Original", "E00", ...
    struct('name', "G1_Gabor_Original", 'family', "gabor_original"), ...
    evalCache, struct(), struct('name', "Prod_O1_C2_Min20"), s3Cfg, 0, ...
    @(item) runOriginalGaborItem(item, cfg, gaborOrigRef));
res_G2 = evaluateStep3Candidate("G2_Gabor_P04R_Revised", "E00", ...
    struct('name', "G2_Gabor_P04R_Revised", 'family', "gabor_p04r_revised"), ...
    evalCache, struct(), struct('name', "P04R_O1_C2_Min20"), s3Cfg, 0, ...
    @(item) runRevisedGaborItem(item, revS.selectedCfg, revS.gaborReference));

gaborGroups = buildE07GaborGroups();
e07Res = {};
e07Cal = {};
e07Refs = struct();
for gIdx = 1:numel(gaborGroups)
    grp = gaborGroups{gIdx};
    [grpResults, grpCalTabs, grpRefs] = runSharedNormGaborGroup(grp, calCache, evalCache, ppFixed, s3Cfg);
    for k = 1:numel(grpResults)
        e07Res{end + 1} = grpResults{k}; %#ok<AGROW>
        e07Cal{end + 1} = grpCalTabs{k}; %#ok<AGROW>
        e07Refs.(char(grp.specs{k}.name)) = grpRefs{k};
    end
end
end

function cache = buildImageCache(tbl, repoRoot, cfg, roiCfg, loadGT)
n = height(tbl);
tmpl = struct('image_id', "", 'fabricType', "", 'defectCode', "", 'isDefective', false, ...
    'rawPath', "", 'raw', [], 'I', [], 'roi', [], 'transitionBand', [], 'gt', [], 'fourier', struct());
cache = repmat(tmpl, n, 1);

for j = 1:n
    rawPath = fullfile(repoRoot, tbl.image_path(j));
    raw = imread(rawPath);
    I = preprocessImage(raw, cfg);
    [roi, rInfo] = detectEdgeConnectedROI(I, roiCfg);
    if isfield(rInfo, 'transitionBandMask')
        tBand = rInfo.transitionBandMask;
    else
        tBand = false(size(I));
    end
    gt = false(size(I));
    if loadGT && tbl.is_defective(j) == 1
        gt = imread(fullfile(repoRoot, tbl.mask_path(j))) > 0;
    end
    cache(j).image_id = tbl.image_id(j);
    cache(j).fabricType = tbl.fabric_type(j);
    cache(j).defectCode = tbl.defect_code(j);
    cache(j).isDefective = logical(tbl.is_defective(j) == 1);
    cache(j).rawPath = rawPath;
    cache(j).raw = raw;
    cache(j).I = I;
    cache(j).roi = roi;
    cache(j).transitionBand = tBand;
    cache(j).gt = gt;
end
end

function models = fitAllFabricFourierModels(calCache, fCfg)
fabrics = unique([calCache.fabricType]);
models = struct();
for fi = 1:numel(fabrics)
    fab = fabrics(fi);
    idx = find([calCache.fabricType] == fab);
    imgs = cell(numel(idx), 1);
    rois = cell(numel(idx), 1);
    for j = 1:numel(idx)
        imgs{j} = calCache(idx(j)).I;
        rois{j} = calCache(idx(j)).roi;
    end
    models.(char("f_" + fab)) = fourierWeaveModel('fit', imgs, rois, fCfg);
end
end

function cache = attachFourierCache(cache, fourierModels, fCfg)
for j = 1:numel(cache)
    fabKey = char("f_" + cache(j).fabricType);
    [resMap, perMap, fDiag] = fourierWeaveModel('apply', cache(j).I, cache(j).roi, fourierModels.(fabKey), fCfg);
    cache(j).fourier = struct('residual', resMap, 'periodic', perMap, ...
        'maxImaginaryResidual', fDiag.maxImaginaryResidual);
end
end

function refMap = step1RefsToFabricMap(s1Refs)
refMap = struct();
for k = 1:numel(s1Refs)
    fabKey = char("f_" + s1Refs(k).fabricType);
    refMap.(fabKey) = struct('fabricType', s1Refs(k).fabricType, 'threshold', s1Refs(k).model.threshold);
end
end

function [finalMask, rawMask, effROI, transBand, dSec, pSec, thrVal, score] = ...
    runOriginalGaborItem(item, cfg, gaborRefs)
ref = gaborRefs([gaborRefs.fabricType] == item.fabricType);
gRef = struct('fabricType', ref.fabricType, 'gabor', ref.model);
tD = tic;
[rawMask, score] = detectGabor(item.I, cfg, gRef);
dSec = toc(tD);
tP = tic;
finalMask = postprocessMask(rawMask, cfg);
pSec = toc(tP);
effROI = true(size(item.I));
transBand = false(size(item.I));
thrVal = cfg.gabor.scoreThreshold;
end

function [finalMask, rawMask, effROI, transBand, dSec, pSec, thrVal, score] = ...
    runRevisedGaborItem(item, revCfg, gaborReference)
ref = gaborReference([gaborReference.fabricType] == item.fabricType);
tD = tic;
Irev = preprocessImage(item.raw, revCfg);
effROI = detectFabricROI(Irev, revCfg);
[rawMask, score] = detectGabor(Irev, revCfg, ref);
dSec = toc(tD);
tP = tic;
finalMask = postprocessMask(rawMask, revCfg);
if revCfg.gabor.useFabricROI
    finalMask = finalMask & effROI;
end
pSec = toc(tP);
transBand = false(size(Irev));
thrVal = revCfg.gabor.scoreThreshold;
end

function printSummaryLine(row)
fprintf('  %-38s [%s] | Ov:%2d/63 IoU10:%2d IoU50:%2d Reg:%2d/76 | mF1:%.4f MF1:%.3f MIoU:%.3f | NA:%2d/28 | Sm:%2d/10 | MAE:%5.0f Med:%4.0f +-25:%2d | %.1fms\n', ...
    char(row.config), char(row.experiment_group), ...
    row.overlap_1px, row.iou_ge_010, row.iou_ge_050, row.matched_gt_1to1, ...
    row.micro_f1, row.macro_f1, row.macro_iou, ...
    row.normal_alarms, row.small_overlap_1px, ...
    row.area_mae_px, row.area_medae_px, row.within_25pct, row.mean_det_ms);
end

function ensureDir(p)
if ~isfolder(p)
    mkdir(p);
end
end

function gaborGroups = buildE07GaborGroups()
gaborGroups = { ...
    struct('normMode', "none", 'specs', {{ ...
        struct('name', "G3_Gabor_Step1ROI_Thr3", 'family', "gabor_variant", ...
            'normMode', "none", 'aggregation', "rms", 'fixedThreshold', 3.0), ...
        struct('name', "G4_Gabor_Step1ROI_RobustThr", 'family', "gabor_variant", ...
            'normMode', "none", 'aggregation', "rms", 'fixedThreshold', [])}}), ...
    struct('normMode', "global_robust", 'specs', {{ ...
        struct('name', "G5_Gabor_GlobalContrastNorm", 'family', "gabor_variant", ...
            'normMode', "global_robust", 'aggregation', "rms", 'fixedThreshold', [])}}), ...
    struct('normMode', "local_gaussian", 'specs', {{ ...
        struct('name', "G6_Gabor_LocalContrastNorm", 'family', "gabor_variant", ...
            'normMode', "local_gaussian", 'aggregation', "rms", 'fixedThreshold', []), ...
        struct('name', "G7_Gabor_LocalContrastNorm_Mean", 'family', "gabor_variant", ...
            'normMode', "local_gaussian", 'aggregation', "mean", 'fixedThreshold', [])}})};
end

function [resultsCell, calTabsCell, refsCell] = runSharedNormGaborGroup(grp, calCache, evalCache, ppCfg, s3Cfg)
normMode = grp.normMode;
specs = grp.specs;
nSpecs = numel(specs);
cacheField = char("gabor_" + normMode);

tCalFeat = tic;
fabrics = unique([calCache.fabricType]);
refsCell = cell(nSpecs, 1);
calTabsCell = cell(nSpecs, 1);
for s = 1:nSpecs
    refsCell{s} = struct();
    calTabsCell{s} = cell(numel(fabrics), 1);
end

for fi = 1:numel(fabrics)
    fab = fabrics(fi);
    fabKey = char("f_" + fab);
    idx = find([calCache.fabricType] == fab);
    nImg = numel(idx);
    subCal = calCache(idx);
    for j = 1:nImg
        [~, ~, det] = computeStep3Score(specs{1}, subCal(j).I, subCal(j).roi, struct(), s3Cfg, subCal(j).fourier);
        subCal(j).fourier.(cacheField) = single(det.features);
    end
    for s = 1:nSpecs
        [rMap, cTab] = calibrateStep3(specs{s}, subCal, s3Cfg, struct());
        refsCell{s}.(fabKey) = rMap.(fabKey);
        calTabsCell{s}{fi} = cTab;
    end
end
calSecShared = toc(tCalFeat);
for s = 1:nSpecs
    calTabsCell{s} = vertcat(calTabsCell{s}{:});
end

nEval = numel(evalCache);
evalScoreMaps = cell(nEval, nSpecs);
evalDetSec = zeros(nEval, nSpecs);
for j = 1:nEval
    item = evalCache(j);
    fabKey = char("f_" + item.fabricType);
    tFeat = tic;
    [~, ~, det] = computeStep3Score(specs{1}, item.I, item.roi, struct(), s3Cfg, item.fourier);
    featSec = toc(tFeat);
    pre = item.fourier;
    pre.(cacheField) = det.features;
    for s = 1:nSpecs
        fRef = refsCell{s}.(fabKey);
        tScore = tic;
        [sc, ~] = computeStep3Score(specs{s}, item.I, item.roi, fRef, s3Cfg, pre);
        evalScoreMaps{j, s} = single(sc);
        evalDetSec(j, s) = featSec + toc(tScore);
    end
end

resultsCell = cell(nSpecs, 1);
for s = 1:nSpecs
    spec = specs{s};
    refMap = refsCell{s};
    scCol = evalScoreMaps(:, s);
    dtCol = evalDetSec(:, s);
    idList = [evalCache.image_id];
    resultsCell{s} = evaluateStep3Candidate(spec.name, "E07", spec, evalCache, refMap, ppCfg, s3Cfg, ...
        calSecShared, @(item) runCachedGaborItem(item, idList, scCol, dtCol, refMap, ppCfg));
end
end

function [finalMask, rawMask, effROI, transBand, dSec, pSec, thrVal, score] = ...
    runCachedGaborItem(item, idList, scCol, dtCol, refMap, ppCfg)
j = find(idList == item.image_id, 1);
fabKey = char("f_" + item.fabricType);
thrVal = refMap.(fabKey).threshold;
score = double(scCol{j});
effROI = item.roi;
transBand = item.transitionBand;
dSec = dtCol(j);
[finalMask, ppDiag] = postprocessStep2(score, thrVal, effROI, ppCfg);
rawMask = ppDiag.baseRawMask;
pSec = ppDiag.runtimeSec;
end
