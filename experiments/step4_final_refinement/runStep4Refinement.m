function out = runStep4Refinement(runFigures, stageMode)
%RUNSTEP4REFINEMENT Execute focused Step 4 final refinement experiments (E00-E07).
% Strictly uses the verified development split (seed-42 primary: 56 normal cal,
% 91 eval = 28 normal + 63 defective; E07 multi-seed stays inside 147 dev rows).
% Held-out test images, production src/app/config, and Steps 1-3 remain untouched.
%
% Inputs:
%   runFigures - Logical scalar (default true). Generates 6 focused PNGs.
%   stageMode  - "full" (default) or "e00_e05".

if nargin < 1 || isempty(runFigures)
    runFigures = true;
end
if nargin < 2 || isempty(stageMode)
    stageMode = "full";
end
stageMode = string(stageMode);

step4Dir = fileparts(mfilename('fullpath'));
repoRoot = fileparts(fileparts(step4Dir));

originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath( ...
    fullfile(repoRoot, 'config'), ...
    fullfile(repoRoot, 'src'), ...
    fullfile(repoRoot, 'experiments'), ...
    fullfile(repoRoot, 'experiments', 'step1_roi_ablation'), ...
    fullfile(repoRoot, 'experiments', 'step2_postprocessing'), ...
    fullfile(repoRoot, 'experiments', 'step3_detector_improvement'), ...
    step4Dir);

metricsDir = fullfile(repoRoot, 'results', 'metrics', 'step4_final_refinement');
figuresDir = fullfile(repoRoot, 'results', 'figures', 'step4_final_refinement');
calDir = fullfile(repoRoot, 'results', 'calibration', 'step4_final_refinement');
ensureDir(metricsDir);
ensureDir(figuresDir);
ensureDir(calDir);

cfg = defaultConfig();
roiCfgBase = defaultStep1ROIConfig();
s3Cfg = defaultStep3Config();
s4Cfg = defaultStep4Config();

fprintf('=== Step 4: Targeted Final Detector Refinement & Production Candidate Selection ===\n');
fprintf('Mode: %s | Loading verified seed-42 dev split...\n', stageMode);
[calTbl, evalTbl, devAll] = loadDevSplitStep1(repoRoot);

tLoad = tic;
calBase = preloadDevImages(calTbl, repoRoot, cfg, false);
evalBase = preloadDevImages(evalTbl, repoRoot, cfg, true);
fprintf('  Preloaded 56 cal + 91 eval dev images in %.2f s.\n', toc(tLoad));

% Build Step 1 baseline ROI + Fourier cache (buf=24, useStripedMarginSeed=false).
[calCacheB24, evalCacheB24, fModelsB24, fourierFitSec] = buildROIFourierCaches( ...
    calBase, evalBase, roiCfgBase, false, s4Cfg.boundaryRefinement, s3Cfg.fourier);

s3BundlePath = fullfile(repoRoot, 'results', 'calibration', 'step3_detector_improvement', 'step3_shortlist_references.mat');
assert(isfile(s3BundlePath), 'runStep4Refinement:MissingStep3Bundle', ...
    'Step 3 shortlist bundle not found at %s.', s3BundlePath);
s3Bundle = load(s3BundlePath);

specD28 = struct('name', "DoG_2_8_Orig", 'family', "dog_single", 'sigmaSmall', 2.0, 'sigmaLarge', 8.0);
specF2 = struct('name', "F2_Fourier_ResSmooth1", 'family', "fourier_residual_mag", 'smoothSigmaPx', 1.0);
specHybRMS = struct('name', "E08_F2_plus_DoG28_RMS", 'family', "cue_fusion", 'fusionMode', "rms", ...
    'cues', {{specF2, specD28}});
specHybMax = struct('name', "E08_F2_plus_DoG28_Max", 'family', "cue_fusion", 'fusionMode', "max", ...
    'cues', {{specF2, specD28}});

ppP1 = s3Cfg.fixedPostprocessing;
ppMin10 = ppP1; ppMin10.name = "Step3_O0_C0_Min10"; ppMin10.minAreaPx = 10;
ppConfC8 = makeConfPP("Step2_C8_O0_C0_Std20_S10_P135_M118", 10, 1.35, 1.18);
ppConfStrict = makeConfPP("E04_ConfStrict_Std20_S10_P150_M125", 10, 1.50, 1.25);

allSummary = {};
allPerImage = {};
refVerifRows = {};
roiBufRows = {};
boundaryRows = {};
calStabRows = {};
glcmRows = {};

% =========================================================================
% E00: Reference Verification (D_P1, Hybrid RMS+ConfC8, Max+ConfC8, F2+Min10)
% =========================================================================
fprintf('\n--- E00: Reference Verification ---\n');
[refD28_B24, ~, calSecD28] = calibrateStep3(specD28, calCacheB24, s3Cfg, fModelsB24);
[refF2_B24, ~, calSecF2] = calibrateStep3(specF2, calCacheB24, s3Cfg, fModelsB24);
[refRMS_B24, ~, calSecRMS] = calibrateStep3(specHybRMS, calCacheB24, s3Cfg, fModelsB24, {refF2_B24, refD28_B24});
[refMax_B24, ~, calSecMax] = calibrateStep3(specHybMax, calCacheB24, s3Cfg, fModelsB24, {refF2_B24, refD28_B24});

thrDiffRMS = abs(refRMS_B24.f_00.threshold - s3Bundle.bestBalanced.ref.f_00.threshold);
fprintf('  Step 3 bundle threshold verification (Fabric 00 Hybrid RMS): |diff| = %.2e\n', thrDiffRMS);

res_DP1 = evaluateStep3Candidate("Ref_D_P1", "E00", specD28, evalCacheB24, refD28_B24, ppP1, s3Cfg, calSecD28);
res_HybRMS = evaluateStep3Candidate("CandA_Hybrid_RMS_ConfC8", "E00", specHybRMS, evalCacheB24, refRMS_B24, ppConfC8, s3Cfg, calSecF2 + calSecD28 + calSecRMS + fourierFitSec);
res_HybMax = evaluateStep3Candidate("CandD_Hybrid_Max_ConfC8", "E00", specHybMax, evalCacheB24, refMax_B24, ppConfC8, s3Cfg, calSecF2 + calSecD28 + calSecMax + fourierFitSec);
res_F2Min10 = evaluateStep3Candidate("CandC_Fourier_F2_Min10", "E00", specF2, evalCacheB24, refF2_B24, ppMin10, s3Cfg, calSecF2 + fourierFitSec);

for rCell = {res_DP1, res_HybRMS, res_HybMax, res_F2Min10}
    r = rCell{1};
    allSummary{end + 1} = r.summaryRow; %#ok<AGROW>
    allPerImage{end + 1} = r.perImageTable; %#ok<AGROW>
    refVerifRows{end + 1} = r.summaryRow; %#ok<AGROW>
    printSummaryLine(r.summaryRow);
end

hybB24Cache = precomputeDetectorOutputs(specHybRMS, evalCacheB24, refRMS_B24, ppConfC8, s3Cfg);

% =========================================================================
% E01: Targeted Large Texture-Disruption Investigation (Periodic/Total Ratio)
% =========================================================================
fprintf('\n--- E01: Large Texture-Disruption (Periodic-to-Total Ratio) ---\n');
e01Specs = { ...
    struct('name', "E01_R1_PerRatioDrop_W32_Min400", 'family', "regional_ratio", ...
        'mode', "drop_single", 'windowSizePx', 32, 'minAreaPx', 400, 'gateMultiplier', 1.0), ...
    struct('name', "E01_R2_PerRatioTwoSided_W32_Min400", 'family', "regional_ratio", ...
        'mode', "twosided_single", 'windowSizePx', 32, 'minAreaPx', 400, 'gateMultiplier', 1.0), ...
    struct('name', "E01_R3_PerRatioDrop_W64_Min400", 'family', "regional_ratio", ...
        'mode', "drop_single", 'windowSizePx', 64, 'minAreaPx', 400, 'gateMultiplier', 1.0), ...
    struct('name', "E01_R4_PerRatioMulti_W32_W64_Min400", 'family', "regional_ratio", ...
        'mode', "multiscale_min", 'windowSizesPx', [32, 64], 'minAreaPx', 400, 'gateMultiplier', 1.0), ...
    struct('name', "E01_R5_PerRatioImgNorm_W64_Min400", 'family', "regional_ratio", ...
        'mode', "drop_imgnorm", 'windowSizePx', 64, 'minAreaPx', 400, 'gateMultiplier', 1.0)};

e01Refs = struct();
for k = 1:numel(e01Specs)
    sp = e01Specs{k};
    [rMap, ~, cSec] = computeRegionalTextureRatioStep4('calibrate', sp, calCacheB24, s4Cfg.regional);
    e01Refs.(char(sp.name)) = rMap;
    res = evaluateStep3Candidate(sp.name, "E01", sp, evalCacheB24, rMap, ...
        struct('name', "Regional_Min400"), s3Cfg, cSec, ...
        @(item) runRegionalRatioItem(sp, item, rMap, s4Cfg.regional));
    allSummary{end + 1} = res.summaryRow; %#ok<AGROW>
    allPerImage{end + 1} = res.perImageTable; %#ok<AGROW>
    printSummaryLine(res.summaryRow);
    printLarge010Stats(res.perImageTable, sp.name);
end

% Gated Hybrid combination with cleanest regional ratio candidate (R5 ImgNorm W64).
specR5 = e01Specs{5};
refR5 = e01Refs.E01_R5_PerRatioImgNorm_W64_Min400;
for gMult = [1.00, s4Cfg.regional.strictGateMultiplier]
    gateSpec = specR5;
    gateSpec.gateMultiplier = gMult;
    gTag = strrep(sprintf('%.2f', gMult), '.', 'p');
    gLabel = "E01_Hybrid_plus_R5ImgNorm_Gate" + gTag;
    resG = evaluateStep3Candidate(gLabel, "E01", ...
        struct('name', gLabel, 'family', "hybrid_plus_regional_gate"), evalCacheB24, refR5, ...
        ppConfC8, s3Cfg, 0, @(item) runGatedHybridRegionalItem(item, hybB24Cache, gateSpec, refR5, s4Cfg.regional));
    allSummary{end + 1} = resG.summaryRow; %#ok<AGROW>
    allPerImage{end + 1} = resG.perImageTable; %#ok<AGROW>
    printSummaryLine(resG.summaryRow);
    printLarge010Stats(resG.perImageTable, gLabel);
end

% =========================================================================
% E02: Controlled ROI Transition-Buffer Comparison (buffer = [0, 12, 24])
% =========================================================================
fprintf('\n--- E02: ROI Transition-Buffer Comparison ([0, 12, 24] px) ---\n');
for buf = s4Cfg.roiBufferCandidates
    rCfg = roiCfgBase;
    rCfg.transitionMarginPx = buf;
    if buf == 24
        eC = evalCacheB24;
        rD28 = refD28_B24; rRMS = refRMS_B24;
        cSecD = calSecD28; cSecH = calSecF2 + calSecD28 + calSecRMS + fourierFitSec;
    else
        [cC, eC, fM, fSec] = buildROIFourierCaches(calBase, evalBase, rCfg, false, s4Cfg.boundaryRefinement, s3Cfg.fourier);
        [rD28, ~, cSecD] = calibrateStep3(specD28, cC, s3Cfg, fM);
        [rF2, ~, cSecF] = calibrateStep3(specF2, cC, s3Cfg, fM);
        [rRMS, ~, cSecR] = calibrateStep3(specHybRMS, cC, s3Cfg, fM, {rF2, rD28});
        cSecH = cSecF + cSecD + cSecR + fSec;
    end
    lblD = sprintf("E02_Buf%02d_DP1", buf);
    lblH = sprintf("E02_Buf%02d_HybridRMS_ConfC8", buf);
    resD = evaluateStep3Candidate(lblD, "E02", specD28, eC, rD28, ppP1, s3Cfg, cSecD);
    resH = evaluateStep3Candidate(lblH, "E02", specHybRMS, eC, rRMS, ppConfC8, s3Cfg, cSecH);
    for rCell = {resD, resH}
        r = rCell{1};
        allSummary{end + 1} = r.summaryRow; %#ok<AGROW>
        allPerImage{end + 1} = r.perImageTable; %#ok<AGROW>
        roiBufRows{end + 1} = r.summaryRow; %#ok<AGROW>
        printSummaryLine(r.summaryRow);
    end
end

% =========================================================================
% E03: Conservative Boundary-Artifact Refinement (Symmetric Striped-Margin Seed)
% =========================================================================
fprintf('\n--- E03: Conservative Boundary-Artifact Refinement ---\n');
calCacheE03 = []; evalCacheE03 = []; fModelsE03 = struct();
refD28_E03 = struct(); refF2_E03 = struct(); refRMS_E03 = struct(); refMax_E03 = struct();
calSecE03_Hyb = 0;

for buf = [24, 12]
    rCfg = roiCfgBase;
    rCfg.transitionMarginPx = buf;
    [cC, eC, fM, fSec] = buildROIFourierCaches(calBase, evalBase, rCfg, true, s4Cfg.boundaryRefinement, s3Cfg.fourier);
    [rD28, ~, cSecD] = calibrateStep3(specD28, cC, s3Cfg, fM);
    [rF2, ~, cSecF] = calibrateStep3(specF2, cC, s3Cfg, fM);
    [rRMS, ~, cSecR] = calibrateStep3(specHybRMS, cC, s3Cfg, fM, {rF2, rD28});
    cSecH = cSecF + cSecD + cSecR + fSec;

    if buf == 24
        calCacheE03 = cC; evalCacheE03 = eC; fModelsE03 = fM;
        refD28_E03 = rD28; refF2_E03 = rF2; refRMS_E03 = rRMS;
        [refMax_E03, ~, ~] = calibrateStep3(specHybMax, cC, s3Cfg, fM, {rF2, rD28});
        calSecE03_Hyb = cSecH;
    end

    lblD = sprintf("E03_BoundRef_Buf%02d_DP1", buf);
    lblH = sprintf("E03_BoundRef_Buf%02d_HybridRMS_ConfC8", buf);
    resD = evaluateStep3Candidate(lblD, "E03", specD28, eC, rD28, ppP1, s3Cfg, cSecD);
    resH = evaluateStep3Candidate(lblH, "E03", specHybRMS, eC, rRMS, ppConfC8, s3Cfg, cSecH);
    for rCell = {resD, resH}
        r = rCell{1};
        allSummary{end + 1} = r.summaryRow; %#ok<AGROW>
        allPerImage{end + 1} = r.perImageTable; %#ok<AGROW>
        boundaryRows{end + 1} = r.summaryRow; %#ok<AGROW>
        printSummaryLine(r.summaryRow);
    end
    fab01FP = sum(resH.perImageTable.fp_first512_px(resH.perImageTable.fabric_type == "01"));
    fprintf('  [E03 Buf=%d] Fabric 01 first-512 FP (Hybrid): %d px (vs Step3 33,975 px) | Total ExcGT=%d | Erased=%d\n', ...
        buf, fab01FP, resH.summaryRow.excluded_gt_px, resH.summaryRow.roi_erased_images);
end

% =========================================================================
% E04: Hybrid Calibration & Operating-Point Stability (Seed-42 + LOO)
% =========================================================================
fprintf('\n--- E04: Hybrid Calibration & Operating-Point Stability ---\n');
for k = 1:numel(s4Cfg.stabilityCandidates)
    sc = s4Cfg.stabilityCandidates{k};
    s3Mod = s3Cfg;
    s3Mod.calibration.quantile = sc.quantile;
    s3Mod.calibration.madMultiplier = sc.madMult;

    if sc.ppMode == "P1Min20"
        ppUse = ppP1;
    else
        ppUse = makeConfPP("E04_" + sc.ppMode, sc.smallMinArea, sc.peakRatio, sc.meanRatio);
    end

    [rRMS_mod, ~, cSecM] = calibrateStep3(specHybRMS, calCacheB24, s3Mod, fModelsB24, {refF2_B24, refD28_B24});
    lbl = "E04_" + sc.name;
    res = evaluateStep3Candidate(lbl, "E04", specHybRMS, evalCacheB24, rRMS_mod, ppUse, s3Mod, cSecM);
    allSummary{end + 1} = res.summaryRow; %#ok<AGROW>
    allPerImage{end + 1} = res.perImageTable; %#ok<AGROW>
    calStabRows{end + 1} = res.summaryRow; %#ok<AGROW>
    printSummaryLine(res.summaryRow);
end

looTbl = computeLeaveOneOutSensitivity(specHybRMS, calCacheB24, s3Cfg, fModelsB24, refF2_B24, refD28_B24);
writetable(looTbl, fullfile(metricsDir, 'calibration_loo_sensitivity.csv'));
fprintf('  LOO threshold CV across 7 fabrics (k=1.5 MAD): mean=%.2f%%, max=%.2f%% (Fabric %s)\n', ...
    100 * mean(looTbl.loo_cv_k1p5), 100 * max(looTbl.loo_cv_k1p5), ...
    char(looTbl.fabric_type(find(looTbl.loo_cv_k1p5 == max(looTbl.loo_cv_k1p5), 1))));

% =========================================================================
% E05: Limited Classical GLCM Refinement
% =========================================================================
fprintf('\n--- E05: Limited GLCM Refinement ---\n');
glcmSpecs = { ...
    struct('name', "E05_GLCM_OrigW32_FixedZ3", 'family', "glcm_step4", ...
        'mode', "orig_w32", 'fixedThreshold', 3.0), ...
    struct('name', "E05_GLCM_W32_RobustMaxThr", 'family', "glcm_step4", ...
        'mode', "orig_w32", 'fixedThreshold', []), ...
    struct('name', "E05_GLCM_W16_RobustMaxThr", 'family', "glcm_step4", ...
        'mode', "small_w16", 'fixedThreshold', []), ...
    struct('name', "E05_GLCM_W16_Directional_RobustMaxThr", 'family', "glcm_step4", ...
        'mode', "dir_w16", 'fixedThreshold', [])};

glcmRefs = struct();
for k = 1:numel(glcmSpecs)
    gsp = glcmSpecs{k};
    [gRef, ~, gCalSec] = runGLCMStep4('calibrate', gsp, calCacheB24, cfg, s4Cfg.glcm);
    glcmRefs.(char(gsp.name)) = gRef;
    res = evaluateStep3Candidate(gsp.name, "E05", gsp, evalCacheB24, gRef, ppP1, s3Cfg, gCalSec, ...
        @(item) runGLCMItem(gsp, item, gRef, cfg, s4Cfg.glcm, ppP1));
    allSummary{end + 1} = res.summaryRow; %#ok<AGROW>
    allPerImage{end + 1} = res.perImageTable; %#ok<AGROW>
    glcmRows{end + 1} = res.summaryRow; %#ok<AGROW>
    printSummaryLine(res.summaryRow);
end

if stageMode == "e00_e05"
    summaryTbl = vertcat(allSummary{:});
    perImgTbl = vertcat(allPerImage{:});
    writetable(summaryTbl, fullfile(metricsDir, 'e00_e05_screening_summary.csv'));
    writetable(perImgTbl, fullfile(metricsDir, 'e00_e05_screening_per_image.csv'));
    out = struct('summary', summaryTbl, 'perImage', perImgTbl, 'loo', looTbl);
    return;
end

% =========================================================================
% E06: Limited Final Candidate Combinations (Only Validated Refinements)
% E01 regional branch and E05 GLCM are excluded (negative general trade-off).
% E02 confirmed buf=24; E03 validated symmetric boundary seed (zero GT loss).
% =========================================================================
fprintf('\n--- E06: Limited Final Candidate Comparisons ---\n');
s3Cfg_k25 = s3Cfg;
s3Cfg_k25.calibration.madMultiplier = 2.5;
[refRMS_E03_k25, ~, cSecK25] = calibrateStep3(specHybRMS, calCacheE03, s3Cfg_k25, fModelsE03, {refF2_E03, refD28_E03});

res_E06_Bal = evaluateStep3Candidate("E06_S4_BoundRef_Hybrid_RMS_ConfC8", "E06", ...
    specHybRMS, evalCacheE03, refRMS_E03, ppConfC8, s3Cfg, calSecE03_Hyb);
res_E06_k25 = evaluateStep3Candidate("E06_S4_BoundRef_Hybrid_k2p5_ConfC8", "E06", ...
    specHybRMS, evalCacheE03, refRMS_E03_k25, ppConfC8, s3Cfg_k25, cSecK25);
res_E06_Strict = evaluateStep3Candidate("E06_S4_BoundRef_Hybrid_ConfStrict", "E06", ...
    specHybRMS, evalCacheE03, refRMS_E03, ppConfStrict, s3Cfg, calSecE03_Hyb);
res_E06_Max = evaluateStep3Candidate("E06_S4_BoundRef_Hybrid_Max_ConfC8", "E06", ...
    specHybMax, evalCacheE03, refMax_E03, ppConfC8, s3Cfg, calSecE03_Hyb);
res_E06_F2 = evaluateStep3Candidate("E06_S4_BoundRef_Fourier_F2_Min10", "E06", ...
    specF2, evalCacheE03, refF2_E03, ppMin10, s3Cfg, calSecF2 + fourierFitSec);
res_E06_DP1 = evaluateStep3Candidate("E06_S4_BoundRef_DP1", "E06", ...
    specD28, evalCacheE03, refD28_E03, ppP1, s3Cfg, calSecD28);

for rCell = {res_E06_Bal, res_E06_k25, res_E06_Strict, res_E06_Max, res_E06_F2, res_E06_DP1}
    r = rCell{1};
    allSummary{end + 1} = r.summaryRow; %#ok<AGROW>
    allPerImage{end + 1} = r.perImageTable; %#ok<AGROW>
    printSummaryLine(r.summaryRow);
end

% =========================================================================
% E07: Final Multi-Seed Development Robustness ([7, 19, 42, 71, 101])
% Strictly inside 147 dev images; disjoint 56 cal / 91 eval per seed.
% =========================================================================
fprintf('\n--- E07: Multi-Seed Development Robustness (Seeds 7, 19, 42, 71, 101) ---\n');
robCandidates = { ...
    struct('label', "Ref_D_P1", 'useE03ROI', false, 'kind', "dp1", 'madMult', 1.5, 'ppCfg', ppP1), ...
    struct('label', "CandA_Hybrid_RMS_ConfC8", 'useE03ROI', false, 'kind', "hyb_rms", 'madMult', 1.5, 'ppCfg', ppConfC8), ...
    struct('label', "E06_S4_BoundRef_Hybrid_RMS_ConfC8", 'useE03ROI', true, 'kind', "hyb_rms", 'madMult', 1.5, 'ppCfg', ppConfC8), ...
    struct('label', "E06_S4_BoundRef_Hybrid_k2p5_ConfC8", 'useE03ROI', true, 'kind', "hyb_rms", 'madMult', 2.5, 'ppCfg', ppConfC8), ...
    struct('label', "E06_S4_BoundRef_Hybrid_ConfStrict", 'useE03ROI', true, 'kind', "hyb_rms", 'madMult', 1.5, 'ppCfg', ppConfStrict), ...
    struct('label', "E06_S4_BoundRef_DP1", 'useE03ROI', true, 'kind', "dp1", 'madMult', 1.5, 'ppCfg', ppP1)};

robustnessTbl = runStep4MultiSeedRobustness( ...
    devAll, repoRoot, cfg, roiCfgBase, s3Cfg, s4Cfg, specD28, specF2, specHybRMS, robCandidates);
printRobustnessSummary(robustnessTbl);

% =========================================================================
% Write All 15 CSVs, Calibration Bundle, and 6 Focused Diagnostic Figures
% =========================================================================
tables = struct( ...
    'refVerif', vertcat(refVerifRows{:}), ...
    'summary', vertcat(allSummary{:}), ...
    'perImage', vertcat(allPerImage{:}), ...
    'roiBuf', vertcat(roiBufRows{:}), ...
    'boundary', vertcat(boundaryRows{:}), ...
    'calStab', vertcat(calStabRows{:}), ...
    'glcm', vertcat(glcmRows{:}), ...
    'robustness', robustnessTbl);

shortlistNames = [ ...
    "Ref_D_P1"; "CandA_Hybrid_RMS_ConfC8"; "CandD_Hybrid_Max_ConfC8"; "CandC_Fourier_F2_Min10"; ...
    "E06_S4_BoundRef_Hybrid_RMS_ConfC8"; "E06_S4_BoundRef_Hybrid_k2p5_ConfC8"; ...
    "E06_S4_BoundRef_Hybrid_ConfStrict"; "E06_S4_BoundRef_Hybrid_Max_ConfC8"; ...
    "E06_S4_BoundRef_Fourier_F2_Min10"; "E06_S4_BoundRef_DP1"; ...
    "E05_GLCM_OrigW32_FixedZ3"; "E05_GLCM_W16_RobustMaxThr"];

largeNames = [ ...
    "Ref_D_P1"; "CandA_Hybrid_RMS_ConfC8"; "E06_S4_BoundRef_Hybrid_RMS_ConfC8"; ...
    "E01_R1_PerRatioDrop_W32_Min400"; "E01_R2_PerRatioTwoSided_W32_Min400"; ...
    "E01_R3_PerRatioDrop_W64_Min400"; "E01_R4_PerRatioMulti_W32_W64_Min400"; ...
    "E01_R5_PerRatioImgNorm_W64_Min400"; ...
    "E01_Hybrid_plus_R5ImgNorm_Gate1p00"; "E01_Hybrid_plus_R5ImgNorm_Gate1p20"];

writeStep4Reports(metricsDir, tables, shortlistNames, largeNames);

% Save shortlisted calibration models & exact configurations.
shortlistBundle = struct( ...
    'seed', s4Cfg.primarySeed, ...
    'roiCfgBase', roiCfgBase, ...
    'boundaryRefinement', s4Cfg.boundaryRefinement, ...
    's3Cfg', s3Cfg, ...
    's4Cfg', s4Cfg, ...
    'fourierModels_E03', fModelsE03, ...
    'refD28_E03', refD28_E03, ...
    'refF2_E03', refF2_E03, ...
    'refRMS_E03', refRMS_E03, ...
    'refRMS_E03_k25', refRMS_E03_k25, ...
    'refMax_E03', refMax_E03, ...
    'refGLCM_W16', glcmRefs.E05_GLCM_W16_RobustMaxThr, ...
    'ppConfC8', ppConfC8, ...
    'ppConfStrict', ppConfStrict, ...
    'ppP1', ppP1, ...
    'ppMin10', ppMin10);
save(fullfile(calDir, 'step4_shortlist_references.mat'), '-struct', 'shortlistBundle');
fprintf('\nSaved 15 CSV reports to %s\n', metricsDir);
fprintf('Saved calibration bundle to %s\n', fullfile(calDir, 'step4_shortlist_references.mat'));

figPaths = strings(0, 1);
if runFigures
    fprintf('\nGenerating Step 4 diagnostic figures...\n');
    figPaths = generateStep4Figures( ...
        evalCacheB24, evalCacheE03, refRMS_B24, refRMS_E03, refR5, specHybRMS, specR5, ...
        glcmRefs.E05_GLCM_OrigW32_FixedZ3, glcmRefs.E05_GLCM_W16_RobustMaxThr, ...
        tables.summary, robustnessTbl, ppConfC8, ppP1, cfg, roiCfgBase, s3Cfg, s4Cfg, figuresDir);
    fprintf('  Generated %d diagnostic figures in %s\n', numel(figPaths), figuresDir);
end

out = struct('tables', tables, 'loo', looTbl, 'figPaths', figPaths);
fprintf('\n=== Step 4 Complete ===\n');
end

% =========================================================================
% Local Helpers
% =========================================================================
function robTbl = runStep4MultiSeedRobustness( ...
    devAll, repoRoot, cfg, roiCfgBase, s3Cfg, s4Cfg, specD28, specF2, specHybRMS, candidates)
assert(all(devAll.split == "dev"), 'runStep4MultiSeedRobustness:NonDev', 'Non-dev row detected.');

allBase = preloadDevImages(devAll, repoRoot, cfg, true);
allROI_Step1 = attachROI(allBase, roiCfgBase, false, s4Cfg.boundaryRefinement);
allROI_E03 = attachROI(allBase, roiCfgBase, true, s4Cfg.boundaryRefinement);
allIds = [allBase.image_id];

rows = {};
for si = 1:numel(s4Cfg.robustnessSeeds)
    seed = s4Cfg.robustnessSeeds(si);
    [calT, evalT] = splitGaborDevelopment(devAll, seed);
    assert(height(calT) == 56 && height(evalT) == 91);
    assert(~any(calT.is_defective ~= 0) && ~any(ismember(calT.image_id, evalT.image_id)));

    [~, cLoc] = ismember(calT.image_id, allIds);
    [~, eLoc] = ismember(evalT.image_id, allIds);

    % Build seed-specific Fourier decompositions for both ROI policies.
    [cS1, eS1, fM1] = attachSeedFourier(allROI_Step1(cLoc), allROI_Step1(eLoc), s3Cfg.fourier);
    [cE3, eE3, fM3] = attachSeedFourier(allROI_E03(cLoc), allROI_E03(eLoc), s3Cfg.fourier);

    rD28_1 = calibrateStep3(specD28, cS1, s3Cfg, fM1);
    rF2_1 = calibrateStep3(specF2, cS1, s3Cfg, fM1);
    rRMS_1 = calibrateStep3(specHybRMS, cS1, s3Cfg, fM1, {rF2_1, rD28_1});

    rD28_3 = calibrateStep3(specD28, cE3, s3Cfg, fM3);
    rF2_3 = calibrateStep3(specF2, cE3, s3Cfg, fM3);
    rRMS_3 = calibrateStep3(specHybRMS, cE3, s3Cfg, fM3, {rF2_3, rD28_3});
    s3k25 = s3Cfg; s3k25.calibration.madMultiplier = 2.5;
    rRMS_3_k25 = calibrateStep3(specHybRMS, cE3, s3k25, fM3, {rF2_3, rD28_3});

    for ci = 1:numel(candidates)
        cd = candidates{ci};
        if cd.useE03ROI
            eSub = eE3;
            if cd.kind == "dp1"
                sp = specD28; rm = rD28_3; scfg = s3Cfg;
            elseif cd.madMult == 2.5
                sp = specHybRMS; rm = rRMS_3_k25; scfg = s3k25;
            else
                sp = specHybRMS; rm = rRMS_3; scfg = s3Cfg;
            end
        else
            eSub = eS1;
            if cd.kind == "dp1"
                sp = specD28; rm = rD28_1; scfg = s3Cfg;
            else
                sp = specHybRMS; rm = rRMS_1; scfg = s3Cfg;
            end
        end
        res = evaluateStep3Candidate(cd.label, "E07", sp, eSub, rm, cd.ppCfg, scfg, 0);
        r = res.summaryRow;
        rows{end + 1} = table( ...
            cd.label, seed, r.overlap_1px, r.iou_ge_010, r.iou_ge_050, ...
            r.matched_gt_1to1, r.micro_f1, r.macro_f1, r.macro_iou, ...
            r.normal_alarms, r.small_overlap_1px, r.area_mae_px, r.area_medae_px, ...
            r.within_25pct, r.excluded_gt_px, r.roi_erased_images, r.fp_first512_px, ...
            'VariableNames', { ...
            'config', 'seed', 'overlap_1px', 'iou_ge_010', 'iou_ge_050', ...
            'matched_gt_1to1', 'micro_f1', 'macro_f1', 'macro_iou', ...
            'normal_alarms', 'small_overlap_1px', 'area_mae_px', 'area_medae_px', ...
            'within_25pct', 'excluded_gt_px', 'roi_erased_images', 'fp_first512_px'}); %#ok<AGROW>
    end
    fprintf('  Completed E07 seed %d.\n', seed);
end
robTbl = vertcat(rows{:});
end

function [cSub, eSub, fM] = attachSeedFourier(cSub, eSub, fCfg)
fabrics = unique([cSub.fabricType]);
fM = struct();
for fi = 1:numel(fabrics)
    fab = fabrics(fi);
    ix = find([cSub.fabricType] == fab);
    fM.(char("f_" + fab)) = fourierWeaveModel('fit', {cSub(ix).I}, {cSub(ix).roi}, fCfg);
end
for j = 1:numel(cSub)
    [r, p] = fourierWeaveModel('apply', cSub(j).I, cSub(j).roi, fM.(char("f_" + cSub(j).fabricType)), fCfg);
    cSub(j).fourier = struct('residual', r, 'periodic', p);
end
for j = 1:numel(eSub)
    [r, p] = fourierWeaveModel('apply', eSub(j).I, eSub(j).roi, fM.(char("f_" + eSub(j).fabricType)), fCfg);
    eSub(j).fourier = struct('residual', r, 'periodic', p);
end
end

function printRobustnessSummary(robTbl)
fprintf('\n  === E07 5-Seed Summary (Mean +- SD [Min..Max]) ===\n');
cfgs = unique(robTbl.config, 'stable');
for k = 1:numel(cfgs)
    s = robTbl(robTbl.config == cfgs(k), :);
    fprintf('  %-38s | IoU10:%4.1f+-%.1f | Reg:%4.1f+-%.1f | mF1:%.4f+-%.4f | MIoU:%.3f+-%.3f | NA:%3.1f+-%.1f [%d..%d] | Sm:%3.1f+-%.1f | MAE:%4.0f\n', ...
        char(cfgs(k)), mean(s.iou_ge_010), std(s.iou_ge_010), ...
        mean(s.matched_gt_1to1), std(s.matched_gt_1to1), ...
        mean(s.micro_f1), std(s.micro_f1), mean(s.macro_iou), std(s.macro_iou), ...
        mean(s.normal_alarms), std(s.normal_alarms), min(s.normal_alarms), max(s.normal_alarms), ...
        mean(s.small_overlap_1px), std(s.small_overlap_1px), mean(s.area_mae_px));
end
end

function base = preloadDevImages(tbl, repoRoot, cfg, loadGT)
n = height(tbl);
tmpl = struct('image_id', "", 'fabricType', "", 'defectCode', "", 'isDefective', false, ...
    'raw', [], 'I', [], 'gt', []);
base = repmat(tmpl, n, 1);
for j = 1:n
    raw = imread(fullfile(repoRoot, tbl.image_path(j)));
    I = preprocessImage(raw, cfg);
    gt = false(size(I));
    if loadGT && tbl.is_defective(j) == 1
        gt = imread(fullfile(repoRoot, tbl.mask_path(j))) > 0;
    end
    base(j).image_id = tbl.image_id(j);
    base(j).fabricType = tbl.fabric_type(j);
    base(j).defectCode = tbl.defect_code(j);
    base(j).isDefective = logical(tbl.is_defective(j) == 1);
    base(j).raw = raw;
    base(j).I = I;
    base(j).gt = gt;
end
end

function [calCache, evalCache, fourierModels, fitSec] = buildROIFourierCaches( ...
    calBase, evalBase, roiCfg, useStripedSeed, boundCfg, fCfg)
calCache = attachROI(calBase, roiCfg, useStripedSeed, boundCfg);
evalCache = attachROI(evalBase, roiCfg, useStripedSeed, boundCfg);

tF = tic;
fabrics = unique([calCache.fabricType]);
fourierModels = struct();
for fi = 1:numel(fabrics)
    fab = fabrics(fi);
    idx = find([calCache.fabricType] == fab);
    fourierModels.(char("f_" + fab)) = fourierWeaveModel('fit', {calCache(idx).I}, {calCache(idx).roi}, fCfg);
end
for j = 1:numel(calCache)
    [r, p, d] = fourierWeaveModel('apply', calCache(j).I, calCache(j).roi, ...
        fourierModels.(char("f_" + calCache(j).fabricType)), fCfg);
    calCache(j).fourier = struct('residual', r, 'periodic', p, 'maxImaginaryResidual', d.maxImaginaryResidual);
end
for j = 1:numel(evalCache)
    [r, p, d] = fourierWeaveModel('apply', evalCache(j).I, evalCache(j).roi, ...
        fourierModels.(char("f_" + evalCache(j).fabricType)), fCfg);
    evalCache(j).fourier = struct('residual', r, 'periodic', p, 'maxImaginaryResidual', d.maxImaginaryResidual);
end
fitSec = toc(tF);
end

function cache = attachROI(base, roiCfg, useStripedSeed, boundCfg)
n = numel(base);
tmpl = struct('image_id', "", 'fabricType', "", 'defectCode', "", 'isDefective', false, ...
    'raw', [], 'I', [], 'roi', [], 'transitionBand', [], 'roiInfo', struct(), ...
    'gt', [], 'fourier', struct());
cache = repmat(tmpl, n, 1);
for j = 1:n
    [roi, rInfo] = detectEdgeConnectedROIv2Step4(base(j).I, roiCfg, useStripedSeed, boundCfg);
    cache(j).image_id = base(j).image_id;
    cache(j).fabricType = base(j).fabricType;
    cache(j).defectCode = base(j).defectCode;
    cache(j).isDefective = base(j).isDefective;
    cache(j).raw = base(j).raw;
    cache(j).I = base(j).I;
    cache(j).roi = roi;
    cache(j).transitionBand = rInfo.transitionBandMask;
    cache(j).roiInfo = rInfo;
    cache(j).gt = base(j).gt;
end
end

function pp = makeConfPP(name, smallMin, peakR, meanR)
s3 = defaultStep3Config();
pp = s3.fixedPostprocessing;
pp.name = string(name);
pp.useConfidenceFilter = true;
pp.standardMinAreaPx = 20;
pp.smallMinAreaPx = smallMin;
pp.strongPeakRatio = peakR;
pp.minMeanRatio = meanR;
end

function cache = precomputeDetectorOutputs(spec, evalCache, refMap, ppCfg, s3Cfg)
n = numel(evalCache);
cache = repmat(struct('image_id', "", 'finalMask', [], 'rawMask', [], ...
    'score', [], 'effROI', [], 'detSec', 0, 'ppSec', 0, 'thrVal', 0), n, 1);
for j = 1:n
    item = evalCache(j);
    fRef = refMap.(char("f_" + item.fabricType));
    [sc, effROI, det] = computeStep3Score(spec, item.I, item.roi, fRef, s3Cfg, item.fourier);
    [fm, ppD] = postprocessStep2(sc, fRef.threshold, effROI, ppCfg);
    cache(j).image_id = item.image_id;
    cache(j).finalMask = fm;
    cache(j).rawMask = ppD.baseRawMask;
    cache(j).score = single(sc);
    cache(j).effROI = effROI;
    cache(j).detSec = det.runtimeSec;
    cache(j).ppSec = ppD.runtimeSec;
    cache(j).thrVal = fRef.threshold;
end
end

function [finalMask, rawMask, effROI, transBand, dSec, pSec, thrVal, score] = ...
    runRegionalRatioItem(spec, item, refMap, regCfg)
fRef = refMap.(char("f_" + item.fabricType));
[score, effROI, finalMask, dSec, rawMask, pSec] = ...
    computeRegionalTextureRatioStep4('score', spec, item, fRef, regCfg);
transBand = item.transitionBand;
thrVal = fRef.threshold;
end

function [finalMask, rawMask, effROI, transBand, dSec, pSec, thrVal, score] = ...
    runGatedHybridRegionalItem(item, hybCache, gateSpec, regRefMap, regCfg)
idx = find([hybCache.image_id] == item.image_id, 1);
h = hybCache(idx);
fRef = regRefMap.(char("f_" + item.fabricType));
[regScore, regROI, regMask, rDetSec, regRaw, rPpSec] = ...
    computeRegionalTextureRatioStep4('score', gateSpec, item, fRef, regCfg);

effROI = h.effROI & regROI;
rawMask = (h.rawMask | regRaw) & effROI;
finalMask = (h.finalMask | regMask) & effROI;
regThr = max(gateSpec.gateMultiplier * fRef.threshold, 1e-12);
score = max(double(h.score) / max(h.thrVal, 1e-12), regScore / regThr);
score(~effROI) = 0;
dSec = h.detSec + rDetSec;
pSec = h.ppSec + rPpSec;
thrVal = 1.0;
transBand = item.transitionBand;
end

function [finalMask, rawMask, effROI, transBand, dSec, pSec, thrVal, score] = ...
    runGLCMItem(spec, item, refMap, baseCfg, glcmCfg, ppCfg)
fRef = refMap.(char("f_" + item.fabricType));
[score, effROI, rawMask, finalMask, dSec, pSec] = ...
    runGLCMStep4('detect', spec, item, fRef, baseCfg, glcmCfg, ppCfg);
transBand = item.transitionBand;
thrVal = fRef.threshold;
end

function looTbl = computeLeaveOneOutSensitivity(specHyb, calCache, s3Cfg, fModels, refF2, refD28)
fabrics = unique([calCache.fabricType]);
rows = cell(numel(fabrics), 1);
for fi = 1:numel(fabrics)
    fab = fabrics(fi);
    fabKey = char("f_" + fab);
    idx = find([calCache.fabricType] == fab);
    nImg = numel(idx);
    qVals = zeros(nImg, 1);
    maxVals = zeros(nImg, 1);

    tmpRef = struct('subRefs', {{refF2.(fabKey), refD28.(fabKey)}}, ...
        'subThresholds', [refF2.(fabKey).threshold, refD28.(fabKey).threshold], ...
        'fourierModel', fModels.(fabKey));
    for j = 1:nImg
        item = calCache(idx(j));
        [sc, effROI] = computeStep3Score(specHyb, item.I, item.roi, tmpRef, s3Cfg, item.fourier);
        sv = sort(single(sc(effROI)));
        qIdx = min(numel(sv), max(1, ceil(0.9999 * numel(sv))));
        qVals(j) = double(sv(qIdx));
        maxVals(j) = double(sv(end));
    end

    looK15 = zeros(nImg, 1);
    looK25 = zeros(nImg, 1);
    looMax = zeros(nImg, 1);
    for leave = 1:nImg
        subQ = qVals((1:nImg) ~= leave);
        subM = maxVals((1:nImg) ~= leave);
        mQ = median(subQ); madQ = 1.4826 * median(abs(subQ - mQ));
        looK15(leave) = mQ + 1.5 * max(madQ, 0.02);
        looK25(leave) = mQ + 2.5 * max(madQ, 0.02);
        mM = median(subM); madM = 1.4826 * median(abs(subM - mM));
        looMax(leave) = mM + 0.5 * max(madM, 0.02);
    end
    rows{fi} = table(fab, nImg, mean(looK15), std(looK15), std(looK15) / mean(looK15), ...
        min(looK15), max(looK15), mean(looK25), std(looK25) / mean(looK25), ...
        mean(looMax), std(looMax) / mean(looMax), ...
        'VariableNames', {'fabric_type', 'n_cal', 'loo_mean_k1p5', 'loo_std_k1p5', ...
        'loo_cv_k1p5', 'loo_min_k1p5', 'loo_max_k1p5', 'loo_mean_k2p5', 'loo_cv_k2p5', ...
        'loo_mean_max0p5', 'loo_cv_max0p5'});
end
looTbl = vertcat(rows{:});
end

function ids = large010Ids()
ids = ["0072_010_03"; "0073_010_03"; "0075_010_03"; "0102_010_03"; "0105_010_03"];
end

function printLarge010Stats(perImgTbl, label)
sub = perImgTbl(ismember(perImgTbl.image_id, large010Ids()), :);
fprintf('    [010 Large 5 imgs] %-38s | sumTP=%5d/59518 | sumFP=%6d | 0102 IoU=%.3f (TP=%5d FP=%4d)\n', ...
    char(label), sum(sub.tp), sum(sub.fp), ...
    sub.iou(sub.image_id == "0102_010_03"), sub.tp(sub.image_id == "0102_010_03"), ...
    sub.fp(sub.image_id == "0102_010_03"));
end

function printSummaryLine(row)
fprintf('  %-40s [%s] | Ov:%2d/63 IoU10:%2d IoU50:%2d Reg:%2d/76 | mF1:%.4f MF1:%.3f MIoU:%.3f | NA:%2d/28 | Sm:%2d/10 | MAE:%5.0f Med:%4.0f +-25:%2d | ExcGT:%4d | %.1fms\n', ...
    char(row.config), char(row.experiment_group), ...
    row.overlap_1px, row.iou_ge_010, row.iou_ge_050, row.matched_gt_1to1, ...
    row.micro_f1, row.macro_f1, row.macro_iou, ...
    row.normal_alarms, row.small_overlap_1px, ...
    row.area_mae_px, row.area_medae_px, row.within_25pct, ...
    row.excluded_gt_px, row.mean_det_ms);
end

function ensureDir(p)
if ~isfolder(p)
    mkdir(p);
end
end
