function result = evaluateStep3Candidate( ...
    expLabel, expGroup, methodSpec, evalCache, refByFabric, ppCfg, s3Cfg, calRuntimeSec, customRunner)
%EVALUATESTEP3CANDIDATE Evaluate one detector + postprocessing candidate on dev.
% Reuses evaluateMetricsStep1() and postprocessStep2() so every metric
% matches Steps 1 and 2 identically against full-image canonical GT.

nEval = numel(evalCache);
records = cell(nEval, 1);
detRuntime = zeros(nEval, 1);
ppRuntime = zeros(nEval, 1);
rawHitFlags = false(nEval, 1);
ppLostFlags = false(nEval, 1);
evalScoreMax = zeros(nEval, 1);
evalThrVec = zeros(nEval, 1);

for j = 1:nEval
    item = evalCache(j);
    fabKey = char("f_" + item.fabricType);

    if nargin >= 9 && ~isempty(customRunner)
        [finalMask, rawMask, effROI, transBand, dSec, pSec, thrVal, scMap] = customRunner(item);
    else
        fRef = refByFabric.(fabKey);
        thrVal = fRef.threshold;
        [scMap, effROI, det] = computeStep3Score(methodSpec, item.I, item.roi, fRef, s3Cfg, item.fourier);
        dSec = det.runtimeSec;
        [finalMask, ppDiag] = postprocessStep2(scMap, thrVal, effROI, ppCfg);
        rawMask = ppDiag.baseRawMask;
        pSec = ppDiag.runtimeSec;
        transBand = item.transitionBand;
    end

    rec = evaluateMetricsStep1(finalMask, rawMask, item.gt, effROI, transBand, item.isDefective, 0.10);
    rec.image_id = item.image_id;
    rec.fabric_type = item.fabricType;
    rec.defect_code = item.defectCode;
    rec.detectorRuntimeSec = dSec;
    rec.postprocessRuntimeSec = pSec;
    rec.threshold = thrVal;

    records{j} = rec;
    detRuntime(j) = dSec;
    ppRuntime(j) = pSec;
    evalThrVec(j) = thrVal;

    if item.isDefective
        rawHitFlags(j) = rec.rawTP > 0;
        ppLostFlags(j) = (rec.rawTP > 0) && (rec.TP == 0);
    end
    if ~isempty(scMap) && any(effROI(:))
        evalScoreMax(j) = max(scMap(effROI));
    end
end

perImageTable = buildPerImageTable(expLabel, expGroup, records);
summaryRow = buildSummaryRow(expLabel, expGroup, methodSpec, ppCfg, perImageTable, ...
    rawHitFlags, ppLostFlags, detRuntime, ppRuntime, calRuntimeSec, evalScoreMax, evalThrVec);

result = struct();
result.label = string(expLabel);
result.experimentGroup = string(expGroup);
result.summaryRow = summaryRow;
result.perImageTable = perImageTable;
result.records = records;
end

function T = buildPerImageTable(expLabel, expGroup, records)
%BUILDPERIMAGETABLE Convert struct cell array into a flat per-image table.

n = numel(records);
image_id = strings(n, 1);
fabric_type = strings(n, 1);
defect_code = strings(n, 1);
is_defective = false(n, 1);
heightPx = zeros(n, 1);
widthPx = zeros(n, 1);
gt_px = zeros(n, 1);
retained_gt_px = zeros(n, 1);
excluded_gt_px = zeros(n, 1);
roi_area_pct = zeros(n, 1);
gt_comp_count = zeros(n, 1);
gt_comp_partial = zeros(n, 1);
gt_comp_erased = zeros(n, 1);
img_affected_roi = false(n, 1);
img_erased_roi = false(n, 1);
raw_tp = zeros(n, 1);
raw_fp = zeros(n, 1);
tp = zeros(n, 1);
fp = zeros(n, 1);
fn = zeros(n, 1);
tn = zeros(n, 1);
precision = zeros(n, 1);
recall = zeros(n, 1);
f1 = zeros(n, 1);
iou = zeros(n, 1);
pred_px = zeros(n, 1);
pred_comp_count = zeros(n, 1);
matched_gt_1to1 = zeros(n, 1);
unmatched_pred = zeros(n, 1);
overlap_1px = false(n, 1);
iou_ge_001 = false(n, 1);
iou_ge_010 = false(n, 1);
iou_ge_050 = false(n, 1);
normal_alarm = false(n, 1);
signed_area_err = zeros(n, 1);
abs_area_err = zeros(n, 1);
within_25pct = false(n, 1);
fp_first512 = zeros(n, 1);
fp_outside512 = zeros(n, 1);
fp_transition = zeros(n, 1);
det_sec = zeros(n, 1);
pp_sec = zeros(n, 1);
thr_val = zeros(n, 1);

for j = 1:n
    r = records{j};
    image_id(j) = r.image_id;
    fabric_type(j) = r.fabric_type;
    defect_code(j) = r.defect_code;
    is_defective(j) = r.isDefective;
    heightPx(j) = r.height;
    widthPx(j) = r.width;
    gt_px(j) = r.gtPx;
    retained_gt_px(j) = r.retainedGtPx;
    excluded_gt_px(j) = r.excludedGtPx;
    roi_area_pct(j) = r.roiAreaPct;
    gt_comp_count(j) = r.gtCompCount;
    gt_comp_partial(j) = r.gtCompPartiallyExcluded;
    gt_comp_erased(j) = r.gtCompCompletelyErased;
    img_affected_roi(j) = r.imageAffectedByROI;
    img_erased_roi(j) = r.imageCompletelyErased;
    raw_tp(j) = r.rawTP;
    raw_fp(j) = r.rawFP;
    tp(j) = r.TP;
    fp(j) = r.FP;
    fn(j) = r.FN;
    tn(j) = r.TN;
    precision(j) = r.precision;
    recall(j) = r.recall;
    f1(j) = r.f1;
    iou(j) = r.iou;
    pred_px(j) = r.predictedPx;
    pred_comp_count(j) = r.predCompCount;
    matched_gt_1to1(j) = r.matchedGtRegions1to1;
    unmatched_pred(j) = r.unmatchedPredRegions;
    overlap_1px(j) = r.hasOverlap1Px;
    iou_ge_001(j) = r.iouGe001;
    iou_ge_010(j) = r.iouGe010;
    iou_ge_050(j) = r.iouGe050;
    normal_alarm(j) = r.normalAlarm;
    signed_area_err(j) = r.signedAreaErrorPx;
    abs_area_err(j) = r.absAreaErrorPx;
    within_25pct(j) = r.within25Pct;
    fp_first512(j) = r.fpFirst512Px;
    fp_outside512(j) = r.fpOutside512Px;
    fp_transition(j) = r.fpTransitionBandPx;
    det_sec(j) = r.detectorRuntimeSec;
    pp_sec(j) = r.postprocessRuntimeSec;
    thr_val(j) = r.threshold;
end

T = table( ...
    repmat(string(expLabel), n, 1), repmat(string(expGroup), n, 1), ...
    image_id, fabric_type, defect_code, is_defective, heightPx, widthPx, ...
    gt_px, retained_gt_px, excluded_gt_px, roi_area_pct, ...
    gt_comp_count, gt_comp_partial, gt_comp_erased, img_affected_roi, img_erased_roi, ...
    raw_tp, raw_fp, tp, fp, fn, tn, precision, recall, f1, iou, ...
    pred_px, pred_comp_count, matched_gt_1to1, unmatched_pred, ...
    overlap_1px, iou_ge_001, iou_ge_010, iou_ge_050, normal_alarm, ...
    signed_area_err, abs_area_err, within_25pct, ...
    fp_first512, fp_outside512, fp_transition, det_sec, pp_sec, thr_val, ...
    'VariableNames', { ...
    'config', 'experiment_group', ...
    'image_id', 'fabric_type', 'defect_code', 'is_defective', 'height', 'width', ...
    'gt_px', 'retained_gt_px', 'excluded_gt_px', 'roi_area_pct', ...
    'gt_comp_count', 'gt_comp_partial', 'gt_comp_erased', 'img_affected_roi', 'img_erased_roi', ...
    'raw_tp', 'raw_fp', 'tp', 'fp', 'fn', 'tn', 'precision', 'recall', 'f1', 'iou', ...
    'pred_px', 'pred_comp_count', 'matched_gt_1to1', 'unmatched_pred', ...
    'overlap_1px', 'iou_ge_001', 'iou_ge_010', 'iou_ge_050', 'normal_alarm', ...
    'signed_area_err_px', 'abs_area_err_px', 'within_25pct', ...
    'fp_first512_px', 'fp_outside512_px', 'fp_transition_px', ...
    'detector_runtime_sec', 'postprocess_runtime_sec', 'threshold'});
end

function row = buildSummaryRow(expLabel, expGroup, methodSpec, ppCfg, T, ...
    rawHitFlags, ppLostFlags, detRuntime, ppRuntime, calRuntimeSec, evalScoreMax, evalThrVec)
%BUILDSUMMARYROW Aggregate all Step 3 metrics across the 91 dev eval images.

defMask = T.is_defective;
normMask = ~defMask;
smallMask = defMask & (T.gt_px < 20);
largeMask = defMask & (T.gt_px >= 1000);

tpTot = sum(T.tp);
fpTot = sum(T.fp);
fnTot = sum(T.fn);
tnTot = sum(T.tn);

microPrec = safeRatio(tpTot, tpTot + fpTot);
microRec = safeRatio(tpTot, tpTot + fnTot);
microF1 = safeRatio(2 * tpTot, 2 * tpTot + fpTot + fnTot);
microIoU = safeRatio(tpTot, tpTot + fpTot + fnTot);

macroF1 = mean(T.f1(defMask), 'omitnan');
macroIoU = mean(T.iou(defMask), 'omitnan');

normFP = sum(T.fp(normMask));
normTN = sum(T.tn(normMask));
normFPR = safeRatio(normFP, normFP + normTN);
normPredAreaMean = mean(T.pred_px(normMask));

areaMAE = mean(T.abs_area_err_px(defMask));
areaMedAE = median(T.abs_area_err_px(defMask));
areaSignedBias = mean(T.signed_area_err_px(defMask));
within25 = nnz(T.within_25pct(defMask));

gtTot = sum(T.gt_px(defMask));
retGtTot = sum(T.retained_gt_px(defMask));
excGtTot = sum(T.excluded_gt_px(defMask));
gtCovPct = 100 * safeRatio(retGtTot, gtTot);

rawDefMaxRatio = mean(evalScoreMax(defMask) ./ max(evalThrVec(defMask), 1e-12));
rawNormMaxRatio = mean(evalScoreMax(normMask) ./ max(evalThrVec(normMask), 1e-12));

fam = "";
if isstruct(methodSpec) && isfield(methodSpec, 'family')
    fam = string(methodSpec.family);
end
ppName = "";
if isstruct(ppCfg) && isfield(ppCfg, 'name')
    ppName = string(ppCfg.name);
end

row = table( ...
    string(expLabel), string(expGroup), fam, ppName, ...
    nnz(defMask), nnz(normMask), ...
    nnz(rawHitFlags), nnz(T.overlap_1px(defMask)), nnz(ppLostFlags), ...
    nnz(T.iou_ge_001(defMask)), nnz(T.iou_ge_010(defMask)), nnz(T.iou_ge_050(defMask)), ...
    sum(T.matched_gt_1to1(defMask)), sum(T.gt_comp_count(defMask)), sum(T.unmatched_pred), ...
    nnz(T.normal_alarm(normMask)), normFPR, normPredAreaMean, ...
    tpTot, fpTot, fnTot, tnTot, ...
    sum(T.raw_tp), sum(T.raw_fp), ...
    microPrec, microRec, microF1, microIoU, macroF1, macroIoU, ...
    areaMAE, areaMedAE, areaSignedBias, within25, ...
    nnz(T.overlap_1px(smallMask)), nnz(smallMask), ...
    nnz(T.iou_ge_010(largeMask)), nnz(largeMask), ...
    sum(T.fp_first512_px), sum(T.fp_outside512_px), sum(T.fp_transition_px), ...
    mean(T.roi_area_pct), retGtTot, excGtTot, gtCovPct, ...
    nnz(T.img_affected_roi(defMask)), sum(T.gt_comp_partial(defMask)), ...
    nnz(T.img_erased_roi(defMask)), sum(T.gt_comp_erased(defMask)), ...
    rawDefMaxRatio, rawNormMaxRatio, ...
    mean(detRuntime) * 1000, mean(ppRuntime) * 1000, double(calRuntimeSec), ...
    'VariableNames', { ...
    'config', 'experiment_group', 'family', 'postprocessing', ...
    'defective_images', 'normal_images', ...
    'raw_overlap_1px', 'overlap_1px', 'pp_lost_images', ...
    'iou_ge_001', 'iou_ge_010', 'iou_ge_050', ...
    'matched_gt_1to1', 'total_gt_comp', 'unmatched_pred_comp', ...
    'normal_alarms', 'normal_fpr', 'normal_mean_pred_px', ...
    'TP', 'FP', 'FN', 'TN', ...
    'raw_TP', 'raw_FP', ...
    'micro_precision', 'micro_recall', 'micro_f1', 'micro_iou', 'macro_f1', 'macro_iou', ...
    'area_mae_px', 'area_medae_px', 'area_signed_bias_px', 'within_25pct', ...
    'small_overlap_1px', 'small_total', ...
    'large_iou_ge_010', 'large_total', ...
    'fp_first512_px', 'fp_outside512_px', 'fp_transition_px', ...
    'mean_roi_area_pct', 'retained_gt_px', 'excluded_gt_px', 'gt_coverage_pct', ...
    'roi_affected_images', 'roi_partial_comp', 'roi_erased_images', 'roi_erased_comp', ...
    'mean_def_max_ratio', 'mean_norm_max_ratio', ...
    'mean_det_ms', 'mean_pp_ms', 'cal_runtime_sec'});
end

function val = safeRatio(num, den)
%SAFERATIO Preserve NaN on 0/0 consistent with evaluateMetrics.m.
if den == 0
    val = NaN;
else
    val = double(num) / double(den);
end
end
