function [calibration, evaluation, devAll] = loadDevSplitStep1(repoRoot)
%LOADDEVSPLITSTEP1 Load and verify the seed-42 development split only.
% Strictly filters dataset/manifest.csv to split == "dev" before exposing
% any paths, then checks exact ID membership against audit/cal.csv and
% audit/eval.csv. Held-out test rows are never returned or accessed.

if nargin < 1 || isempty(repoRoot)
    repoRoot = fileparts(fileparts(fileparts(mfilename('fullpath'))));
end

manifestPath = fullfile(repoRoot, 'dataset', 'manifest.csv');
assert(isfile(manifestPath), 'loadDevSplitStep1:MissingManifest', ...
    'Manifest file not found: %s', manifestPath);

opts = detectImportOptions(manifestPath, 'Delimiter', ',');
opts = setvartype(opts, {'image_id', 'image_path', 'mask_path', 'fabric_type', 'split'}, 'string');
opts = setvartype(opts, 'is_defective', 'double');
manifest = readtable(manifestPath, opts);

% Filter immediately to development rows so test paths are never used.
devAll = sortrows(manifest(manifest.split == "dev", :), 'image_id');
assert(height(devAll) == 147, 'loadDevSplitStep1:UnexpectedDevCount', ...
    'Expected 147 development rows, found %d.', height(devAll));
assert(all(devAll.split == "dev"), 'loadDevSplitStep1:NonDevRow', ...
    'Non-development row detected after filtering.');

[calibration, evaluation] = splitGaborDevelopment(devAll, 42);
calibration = sortrows(calibration, 'image_id');
evaluation = sortrows(evaluation, 'image_id');

assert(height(calibration) == 56 && height(evaluation) == 91, ...
    'loadDevSplitStep1:UnexpectedSplitSizes', ...
    'Expected 56 calibration and 91 evaluation rows.');
assert(~any(calibration.is_defective ~= 0), ...
    'loadDevSplitStep1:DefectiveInCalibration', ...
    'Calibration subset must contain normal images only.');
assert(nnz(evaluation.is_defective == 1) == 63 && nnz(evaluation.is_defective == 0) == 28, ...
    'loadDevSplitStep1:UnexpectedEvalCounts', ...
    'Expected 63 defective and 28 normal evaluation images.');
assert(~any(ismember(calibration.image_id, evaluation.image_id)), ...
    'loadDevSplitStep1:Overlap', ...
    'Calibration and evaluation subsets must be disjoint.');

% Verify exact ID membership against the archived audit split tables.
calAuditPath = fullfile(repoRoot, 'audit', 'cal.csv');
evalAuditPath = fullfile(repoRoot, 'audit', 'eval.csv');
if isfile(calAuditPath) && isfile(evalAuditPath)
    calAudit = readtable(calAuditPath, 'Delimiter', ',', ...
        'ReadVariableNames', true, 'TextType', 'string', 'ExpectedNumVariables', 6);
    evalAudit = readtable(evalAuditPath, 'Delimiter', ',', ...
        'ReadVariableNames', true, 'TextType', 'string', 'ExpectedNumVariables', 6);
    assert(isequal(sort(calibration.image_id), sort(calAudit.image_id)), ...
        'loadDevSplitStep1:CalMismatch', ...
        'Calibration IDs do not match audit/cal.csv.');
    assert(isequal(sort(evaluation.image_id), sort(evalAudit.image_id)), ...
        'loadDevSplitStep1:EvalMismatch', ...
        'Evaluation IDs do not match audit/eval.csv.');
end

% Extract the three-digit defect code from nnnn_ddd_ff image identifiers.
calibration.defect_code = extractDefectCode(calibration.image_id);
evaluation.defect_code = extractDefectCode(evaluation.image_id);
devAll.defect_code = extractDefectCode(devAll.image_id);

% Verify that all development images and canonical masks exist locally.
for k = 1:height(devAll)
    imgFull = fullfile(repoRoot, devAll.image_path(k));
    assert(isfile(imgFull), 'loadDevSplitStep1:MissingImage', ...
        'Missing development image: %s', imgFull);
    if devAll.is_defective(k) == 1
        maskFull = fullfile(repoRoot, devAll.mask_path(k));
        assert(isfile(maskFull), 'loadDevSplitStep1:MissingMask', ...
            'Missing development canonical mask: %s', maskFull);
    end
end
end

function codes = extractDefectCode(imageIds)
%EXTRACTDEFECTCODE Parse the middle ddd token from nnnn_ddd_ff IDs.

n = numel(imageIds);
codes = strings(n, 1);
for k = 1:n
    parts = split(imageIds(k), '_');
    if numel(parts) >= 2
        codes(k) = parts(2);
    else
        codes(k) = "unknown";
    end
end
end
