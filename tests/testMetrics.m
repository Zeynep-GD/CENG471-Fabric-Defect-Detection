function testMetrics()
%TESTMETRICS Verify area analysis and metrics using small masks with hand-calculated results.

repoRoot = fileparts(fileparts(mfilename('fullpath')));
originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(repoRoot, 'src'));
tolerance = 1e-12;

% A valid all-false mask has no regions. Its result still describes the region fields.
empty = false(4, 4);
stats = analyzeDefects(empty);
assert(isequal(fieldnames(stats), {'count';'totalAreaPx';'areaPercent';'regions'}));
assert(isequal([stats.count stats.totalAreaPx stats.areaPercent], [0 0 0]));
assert(isstruct(stats.regions) && isempty(stats.regions));
assert(isequal(fieldnames(stats.regions), {'Area';'BoundingBox'}));

stats = analyzeDefects(true(3, 5));
assert(isequal([stats.count stats.totalAreaPx stats.areaPercent], [1 15 100]));
assert(stats.regions.Area == 15);
assert(isequal(stats.regions.BoundingBox, [0.5 0.5 5 3]));

% A 2-by-3 rectangle and a 3-by-2 rectangle cover 12 of 80 pixels.
rectangles = false(8, 10);
rectangles(2:3, 2:4) = true;
rectangles(5:7, 7:8) = true;
stats = analyzeDefects(rectangles);
assert(stats.count == 2 && stats.totalAreaPx == 12);
assert(abs(stats.areaPercent - 15) < tolerance);
assert(isequal([stats.regions.Area], [6 6]));
assert(isequal(vertcat(stats.regions.BoundingBox), [1.5 1.5 3 2; 6.5 4.5 2 3]));

diagonal = false(3, 4);
diagonal(1, 2) = true;
diagonal(2, 3) = true;
stats = analyzeDefects(diagonal);
assert(stats.count == 1 && stats.totalAreaPx == 2);
assert(isequal(stats.regions.BoundingBox, [1.5 0.5 2 2]));

singlePixel = false(3, 4);
singlePixel(3, 2) = true;
stats = analyzeDefects(singlePixel);
assert(stats.count == 1 && stats.totalAreaPx == 1 && stats.regions.Area == 1);
assert(isequal(stats.regions.BoundingBox, [1.5 2.5 1 1]));
assert(isequal(analyzeDefects(sparse(singlePixel)), stats));

% A center hole leaves eight foreground pixels inside a nine-pixel bounding box.
withHole = true(3, 3);
withHole(2, 2) = false;
stats = analyzeDefects(withHole);
assert(stats.count == 1 && stats.totalAreaPx == 8 && stats.regions.Area == 8);
assert(isequal(stats.regions.BoundingBox, [0.5 0.5 3 3]));
assert(abs(stats.areaPercent - 100 * 8/9) < tolerance);
assertRejects(@() analyzeDefects(false(0, 4)));
assertRejects(@() analyzeDefects(zeros(4)));
assertRejects(@() analyzeDefects(false(2, 2, 2)));
disp('Defect area checks passed.');

gt = logical([1 1 0 0; 1 0 0 0; 0 0 0 0; 0 0 0 0]);
pred = logical([1 1 0 0; 0 1 0 0; 0 0 0 0; 0 0 0 0]);
disjoint = false(4, 4);
disjoint(4, 4) = true;

% Counts are ordered TP, FP, FN, TN. Ratios are precision, recall, F1, IoU.
checkEvaluation(gt, gt, [3 0 0 13], [1 1 1 1]);
checkEvaluation(disjoint, gt, [0 1 3 12], [0 0 0 0]);
checkEvaluation(pred, gt, [2 1 1 12], [2/3 2/3 2/3 1/2]);
checkEvaluation(empty, empty, [0 0 0 16], [NaN NaN NaN NaN]);
checkEvaluation(empty, gt, [0 0 3 13], [NaN 0 0 0]);
checkEvaluation(pred, empty, [0 3 0 13], [0 NaN 0 0]);
assertRejects(@() evaluateMetrics(false(2, 8), gt), 'evaluateMetrics:SizeMismatch');
assertRejects(@() evaluateMetrics(double(pred), gt));
assertRejects(@() evaluateMetrics(pred, double(gt)));
assertRejects(@() evaluateMetrics(false(0, 4), false(0, 4)));
assertRejects(@() evaluateMetrics(false(2, 2, 2), false(2, 2, 2)));
disp('Pixel metric checks passed.');
end

function checkEvaluation(pred, gt, expectedCounts, expectedRatios)
m = evaluateMetrics(pred, gt);
assert(isequal(fieldnames(m), {'TP';'FP';'FN';'TN';'precision';'recall';'f1';'iou'}));
counts = [m.TP m.FP m.FN m.TN];
assert(isequal(counts, expectedCounts));
assert(sum(counts) == numel(gt));
ratios = [m.precision m.recall m.f1 m.iou];
undefined = isnan(expectedRatios);
assert(isequal(isnan(ratios), undefined));
assert(all(abs(ratios(~undefined) - expectedRatios(~undefined)) < 1e-12));
end

function assertRejects(operation, expectedIdentifier)
try
    operation();
catch exception
    if nargin == 2
        assert(strcmp(exception.identifier, expectedIdentifier), exception.message);
    else
        assert(~isempty(exception.identifier) && ~isempty(exception.message));
    end
    return;
end
error('testMetrics:ExpectedError', 'An invalid mask was accepted.');
end
