function shortlistTbl = writeStep3Reports( ...
    metricsDir, refRepTbl, summaryTbl, perImgTbl, calStatsTbl, ...
    detAblationTbl, ppCompTbl, robustnessTbl, shortlistNames)
%WRITESTEP3REPORTS Generate all 15 Step 3 CSV reports from measured results.
% Preserves exact metric definitions and aggregation rules from Steps 1 & 2.

if ~isfolder(metricsDir)
    mkdir(metricsDir);
end

% 1-6. Primary experiment tables.
writetable(refRepTbl, fullfile(metricsDir, 'reference_reproduction.csv'));
writetable(summaryTbl, fullfile(metricsDir, 'experiment_summary.csv'));
writetable(perImgTbl, fullfile(metricsDir, 'per_image_metrics.csv'));
writetable(calStatsTbl, fullfile(metricsDir, 'calibration_statistics.csv'));
writetable(detAblationTbl, fullfile(metricsDir, 'detector_ablation.csv'));
writetable(ppCompTbl, fullfile(metricsDir, 'postprocessing_comparison.csv'));
if ~isempty(robustnessTbl)
    writetable(robustnessTbl, fullfile(metricsDir, 'robustness_summary.csv'));
end

% 7. ROI safety summary across all evaluated configurations.
roiCols = {'config', 'experiment_group', 'family', 'mean_roi_area_pct', ...
    'retained_gt_px', 'excluded_gt_px', 'gt_coverage_pct', ...
    'roi_affected_images', 'roi_partial_comp', 'roi_erased_images', 'roi_erased_comp'};
writetable(summaryTbl(:, roiCols), fullfile(metricsDir, 'roi_safety.csv'));

% 8. Selected / shortlisted configurations table.
shortMask = ismember(summaryTbl.config, shortlistNames);
shortlistTbl = summaryTbl(shortMask, :);
writetable(shortlistTbl, fullfile(metricsDir, 'selected_configurations.csv'));

% 9. Mandatory watchlist per-image diagnostics for shortlisted configurations.
smallIds = unique(perImgTbl.image_id(logical(perImgTbl.is_defective) & perImgTbl.gt_px < 20), 'stable');
mandatoryIds = [ ...
    "0094_027_05"; "0091_030_01"; "0092_030_01"; "0062_022_00"; ...
    "0016_006_02"; "0005_002_01"; "0002_002_00"; ...
    "0102_010_03"; "0072_010_03"; "0073_010_03"; "0075_010_03"; "0105_010_03"; ...
    "0013_000_05"; "0006_000_05"; "0002_000_02"; "0009_000_06"; ...
    "0030_019_02"; "0068_023_02"; "0069_023_02"; "0010_006_02"];
watchIds = unique([smallIds; mandatoryIds], 'stable');

watchSub = perImgTbl(ismember(perImgTbl.config, shortlistNames) & ...
    ismember(perImgTbl.image_id, watchIds), :);
watchCols = {'config', 'image_id', 'fabric_type', 'defect_code', 'is_defective', ...
    'gt_px', 'excluded_gt_px', 'raw_tp', 'raw_fp', 'tp', 'fp', 'fn', ...
    'precision', 'recall', 'f1', 'iou', 'pred_px', 'abs_area_err_px', ...
    'gt_comp_count', 'pred_comp_count', 'matched_gt_1to1', 'normal_alarm', ...
    'detector_runtime_sec', 'postprocess_runtime_sec'};
writetable(watchSub(:, watchCols), fullfile(metricsDir, 'watchlist_results.csv'));

% 10. Small-defect recovery table (all 10 dev defects with GT area < 20 px).
smallSub = perImgTbl(ismember(perImgTbl.config, shortlistNames) & ...
    logical(perImgTbl.is_defective) & perImgTbl.gt_px < 20, watchCols);
writetable(smallSub, fullfile(metricsDir, 'small_defect_recovery.csv'));

% 11. Large class-010 defect analysis (0072, 0073, 0075, 0102, 0105) across
%     shortlisted + regional texture + directional + DoG412 candidates.
largeIds = ["0072_010_03"; "0073_010_03"; "0075_010_03"; "0102_010_03"; "0105_010_03"];
largeCompareNames = unique([shortlistNames(:); ...
    "DoG_4_12"; "DoG_4_12_MaxCal"; "Dir_Fused_HV_DoG"; ...
    "Reg_LocalStd_W32"; "Reg_PeriodicEnergy_W16"; "Reg_PeriodicEnergy_W32"; ...
    "Reg_PeriodicEnergy_ImgNorm_W32"; "Reg_PeriodicEnergy_ImgNorm_W32_MaxCal"], 'stable');
largeSub = perImgTbl(ismember(perImgTbl.config, largeCompareNames) & ...
    ismember(perImgTbl.image_id, largeIds), watchCols);
writetable(largeSub, fullfile(metricsDir, 'large_defect_analysis.csv'));

% 12-14. Stratified breakdowns (fabric, defect code, defect size) for shortlist.
shortPerImg = perImgTbl(ismember(perImgTbl.config, shortlistNames), :);
writetable(buildStratifiedTable(shortPerImg, "fabric_type"), ...
    fullfile(metricsDir, 'fabric_breakdown.csv'));
writetable(buildStratifiedTable(shortPerImg(logical(shortPerImg.is_defective), :), "defect_code"), ...
    fullfile(metricsDir, 'defect_breakdown.csv'));
writetable(buildSizeBreakdownTable(shortPerImg(logical(shortPerImg.is_defective), :)), ...
    fullfile(metricsDir, 'defect_size_breakdown.csv'));
end

function outTbl = buildStratifiedTable(T, groupCol)
%BUILDSTRATIFIEDTABLE Aggregate metrics by (config, groupCol).
cfgs = unique(T.config, 'stable');
groups = unique(T.(groupCol), 'stable');
rows = {};
for ci = 1:numel(cfgs)
    for gi = 1:numel(groups)
        sub = T(T.config == cfgs(ci) & T.(groupCol) == groups(gi), :);
        if isempty(sub)
            continue;
        end
        defMask = logical(sub.is_defective);
        defSub = sub(defMask, :);
        normSub = sub(~defMask, :);
        tp = sum(sub.tp);
        fp = sum(sub.fp);
        fn = sum(sub.fn);
        mF1 = safeRatio(2 * tp, 2 * tp + fp + fn);
        mIoU = safeRatio(tp, tp + fp + fn);
        if isempty(defSub)
            macF1 = NaN; macIoU = NaN; ov = 0; i10 = 0; i50 = 0;
            regM = 0; regT = 0; mae = NaN; medae = NaN; w25 = 0;
        else
            macF1 = mean(defSub.f1, 'omitnan');
            macIoU = mean(defSub.iou, 'omitnan');
            ov = nnz(defSub.overlap_1px);
            i10 = nnz(defSub.iou_ge_010);
            i50 = nnz(defSub.iou_ge_050);
            regM = sum(defSub.matched_gt_1to1);
            regT = sum(defSub.gt_comp_count);
            mae = mean(defSub.abs_area_err_px);
            medae = median(defSub.abs_area_err_px);
            w25 = nnz(defSub.within_25pct);
        end
        na = nnz(normSub.normal_alarm);
        rows{end + 1} = table( ...
            cfgs(ci), groups(gi), height(sub), height(defSub), height(normSub), ...
            ov, i10, i50, regM, regT, na, tp, fp, fn, mF1, mIoU, macF1, macIoU, ...
            mae, medae, w25, sum(sub.fp_first512_px), sum(sub.fp_outside512_px), ...
            'VariableNames', { ...
            'config', char(groupCol), 'n_images', 'n_defective', 'n_normal', ...
            'overlap_1px', 'iou_ge_010', 'iou_ge_050', 'matched_gt_1to1', 'total_gt_comp', ...
            'normal_alarms', 'TP', 'FP', 'FN', 'micro_f1', 'micro_iou', 'macro_f1', 'macro_iou', ...
            'area_mae_px', 'area_medae_px', 'within_25pct', 'fp_first512_px', 'fp_outside512_px'}); %#ok<AGROW>
    end
end
outTbl = vertcat(rows{:});
end

function outTbl = buildSizeBreakdownTable(Tdef)
%BUILDSIZEBREAKDOWNTABLE Stratify defective images into Small/Medium/Large GT.
sizeCat = strings(height(Tdef), 1);
for k = 1:height(Tdef)
    if Tdef.gt_px(k) < 20
        sizeCat(k) = "Small (<20 px)";
    elseif Tdef.gt_px(k) < 1000
        sizeCat(k) = "Medium (20-999 px)";
    else
        sizeCat(k) = "Large (>=1000 px)";
    end
end
Tdef.size_category = sizeCat;
outTbl = buildStratifiedTable(Tdef, "size_category");
end

function val = safeRatio(num, den)
if den == 0
    val = NaN;
else
    val = double(num) / double(den);
end
end
