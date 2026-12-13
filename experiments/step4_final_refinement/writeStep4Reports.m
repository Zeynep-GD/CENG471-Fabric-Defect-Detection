function writeStep4Reports(metricsDir, tables, shortlistNames, largeNames)
%WRITESTEP4REPORTS Write all 15 Step 4 CSV outputs from actual measured data.
% Preserves exact metric definitions and aggregation rules from Steps 1-3.

if ~isfolder(metricsDir)
    mkdir(metricsDir);
end

writetable(tables.refVerif, fullfile(metricsDir, 'reference_verification.csv'));
writetable(tables.summary, fullfile(metricsDir, 'experiment_summary.csv'));
writetable(tables.perImage, fullfile(metricsDir, 'per_image_metrics.csv'));
writetable(tables.roiBuf, fullfile(metricsDir, 'roi_buffer_comparison.csv'));
writetable(tables.boundary, fullfile(metricsDir, 'boundary_artifact_analysis.csv'));
writetable(tables.calStab, fullfile(metricsDir, 'calibration_stability.csv'));
writetable(tables.glcm, fullfile(metricsDir, 'glcm_comparison.csv'));
writetable(tables.robustness, fullfile(metricsDir, 'robustness_summary.csv'));

% ROI safety summary across all evaluated configurations.
roiCols = {'config', 'experiment_group', 'family', 'mean_roi_area_pct', ...
    'retained_gt_px', 'excluded_gt_px', 'gt_coverage_pct', ...
    'roi_affected_images', 'roi_partial_comp', 'roi_erased_images', 'roi_erased_comp'};
writetable(tables.summary(:, roiCols), fullfile(metricsDir, 'roi_safety.csv'));

% Final candidate comparison table.
shortMask = ismember(tables.summary.config, shortlistNames);
writetable(tables.summary(shortMask, :), fullfile(metricsDir, 'final_candidate_comparison.csv'));

P = tables.perImage;
isDef = logical(P.is_defective);

% Mandatory watchlist: all 10 small (<20 px) defects + 16 named IDs + all Fabric 01 defectives.
smallIds = unique(P.image_id(isDef & P.gt_px < 20), 'stable');
namedIds = [ ...
    "0072_010_03"; "0073_010_03"; "0075_010_03"; "0102_010_03"; "0105_010_03"; ...
    "0016_006_02"; "0005_002_01"; "0091_030_01"; "0092_030_01"; "0094_027_05"; ...
    "0062_022_00"; "0002_002_00"; ...
    "0013_000_05"; "0006_000_05"; "0002_000_02"; "0009_000_06"];
fab01DefIds = unique(P.image_id(isDef & P.fabric_type == "01"), 'stable');
watchIds = unique([smallIds; namedIds; fab01DefIds], 'stable');

watchCols = {'config', 'image_id', 'fabric_type', 'defect_code', 'is_defective', ...
    'gt_px', 'excluded_gt_px', 'raw_tp', 'raw_fp', 'tp', 'fp', 'fn', ...
    'precision', 'recall', 'f1', 'iou', 'pred_px', 'abs_area_err_px', ...
    'gt_comp_count', 'pred_comp_count', 'matched_gt_1to1', 'normal_alarm', ...
    'fp_first512_px', 'fp_outside512_px', 'detector_runtime_sec', 'postprocess_runtime_sec'};

watchSub = P(ismember(P.config, shortlistNames) & ismember(P.image_id, watchIds), watchCols);
writetable(watchSub, fullfile(metricsDir, 'watchlist_results.csv'));

% Large class-010 defect analysis across E01 regional + shortlisted configs.
largeIds = ["0072_010_03"; "0073_010_03"; "0075_010_03"; "0102_010_03"; "0105_010_03"];
largeSub = P(ismember(P.config, largeNames) & ismember(P.image_id, largeIds), watchCols);
writetable(largeSub, fullfile(metricsDir, 'large_defect_analysis.csv'));

% Stratified breakdowns (fabric, defect code, defect size) for final shortlist.
shortPerImg = P(ismember(P.config, shortlistNames), :);
writetable(stratifyTable(shortPerImg, "fabric_type"), fullfile(metricsDir, 'fabric_breakdown.csv'));
writetable(stratifyTable(shortPerImg(logical(shortPerImg.is_defective), :), "defect_code"), ...
    fullfile(metricsDir, 'defect_breakdown.csv'));
writetable(stratifySizeTable(shortPerImg(logical(shortPerImg.is_defective), :)), ...
    fullfile(metricsDir, 'defect_size_breakdown.csv'));
end

function outTbl = stratifyTable(T, groupCol)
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
        rows{end + 1} = table( ...
            cfgs(ci), groups(gi), height(sub), height(defSub), height(normSub), ...
            ov, i10, i50, regM, regT, nnz(normSub.normal_alarm), tp, fp, fn, ...
            mF1, mIoU, macF1, macIoU, mae, medae, w25, ...
            sum(sub.excluded_gt_px), sum(sub.fp_first512_px), sum(sub.fp_outside512_px), ...
            'VariableNames', { ...
            'config', char(groupCol), 'n_images', 'n_defective', 'n_normal', ...
            'overlap_1px', 'iou_ge_010', 'iou_ge_050', 'matched_gt_1to1', 'total_gt_comp', ...
            'normal_alarms', 'TP', 'FP', 'FN', 'micro_f1', 'micro_iou', 'macro_f1', 'macro_iou', ...
            'area_mae_px', 'area_medae_px', 'within_25pct', ...
            'excluded_gt_px', 'fp_first512_px', 'fp_outside512_px'}); %#ok<AGROW>
    end
end
outTbl = vertcat(rows{:});
end

function outTbl = stratifySizeTable(Tdef)
cat = strings(height(Tdef), 1);
for k = 1:height(Tdef)
    if Tdef.gt_px(k) < 20
        cat(k) = "Small (<20 px)";
    elseif Tdef.gt_px(k) < 1000
        cat(k) = "Medium (20-999 px)";
    else
        cat(k) = "Large (>=1000 px)";
    end
end
Tdef.size_category = cat;
outTbl = stratifyTable(Tdef, "size_category");
end

function v = safeRatio(a, b)
if b == 0
    v = NaN;
else
    v = double(a) / double(b);
end
end
