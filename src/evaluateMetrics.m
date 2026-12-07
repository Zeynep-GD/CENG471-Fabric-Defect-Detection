function m = evaluateMetrics(pred, gt)
%EVALUATEMETRICS Compare two logical defect masks pixel by pixel.

validateattributes(pred, {'logical'}, {'2d','nonempty'}, mfilename, 'pred');
validateattributes(gt, {'logical'}, {'2d','nonempty'}, mfilename, 'gt');
if ~isequal(size(pred), size(gt))
    error('evaluateMetrics:SizeMismatch', 'pred and gt must have the same height and width.');
end

% Each pixel belongs to exactly one of the four categories.
m.TP = nnz(pred & gt);
m.FP = nnz(pred & ~gt);
m.FN = nnz(~pred & gt);
m.TN = nnz(~pred & ~gt);
assert(m.TP + m.FP + m.FN + m.TN == numel(gt), ...
    'evaluateMetrics:InvalidCounts', 'Confusion counts must cover every pixel.');

m.precision = NaN;
if m.TP + m.FP > 0
    m.precision = m.TP / (m.TP + m.FP);
end
m.recall = NaN;
if m.TP + m.FN > 0
    m.recall = m.TP / (m.TP + m.FN);
end

% Both overlap metrics are undefined only when both foregrounds are empty.
m.f1 = NaN;
m.iou = NaN;
unionArea = m.TP + m.FP + m.FN;
if unionArea > 0
    m.f1 = 2 * m.TP / (2 * m.TP + m.FP + m.FN);
    m.iou = m.TP / unionArea;
end
end
