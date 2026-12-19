function result = runDetection(raw, method, cfg, ref)
%RUNDETECTION Run the selected detector and measure the cleaned defect mask.

if (ischar(method) && isrow(method)) || ...
        (isstring(method) && isscalar(method) && ~ismissing(method))
    method = string(method);
else
    error('runDetection:InvalidMethod', 'Method must be baseline, gabor, glcm, or improved.');
end
if ~ismember(method, ["baseline","gabor","glcm","improved"])
    error('runDetection:InvalidMethod', 'Method must be baseline, gabor, glcm, or improved.');
end
assert(isa(raw,'uint8') && ismatrix(raw) && ~isempty(raw), ...
    'runDetection:InvalidScan','Use a grayscale uint8 scan (0 to 255).');
fixed = defaultConfig();
assert(isstruct(ref) && isscalar(ref) && ...
    all(isfield(ref,{'version','policy','fabricType','ids','threshold'})) && ...
    ref.version==fixed.selected.(method) && isequal(ref.policy,fixed.selected) && ...
    isequal(cfg.selected,fixed.selected) && isfinite(ref.threshold) && ...
    numel(unique(ref.ids))==8,'runDetection:InvalidReference', ...
    'A compatible calibrated reference is required for %s.',method);
if isfield(cfg.general,'fabricType')
    assert(ref.fabricType==cfg.general.fabricType,'runDetection:WrongFabric','Incorrect fabric reference.');
end
timer = tic;
restore = improvedDependencies(); %#ok<NASGU> Keep the path guard alive until return.
if method=="improved"
    [~,parts] = detect14(raw,ref.dualStrict);
    mask = refineMarginAB(raw,parts);
    roi = parts.roi;
    processed = parts.processed;
    rawMask = parts.localSupport | parts.ribbon;
    score = parts.hybridScore;
    score(~roi) = 0;
    label = "Local Fourier-DoG score only (ribbon and recovery in mask)";
else
    [feature,processed,roi] = selectedFeatures(raw,method,fixed);
    local = selectedScore(feature,method,ref.model);
    cols = roi(1,:);
    score = zeros(size(raw),'single');
    score(:,cols) = local;
    rawMask = false(size(raw));
    rawMask(:,cols) = local > ref.threshold;
    mask = false(size(raw));
    mask(:,cols) = selectedMask(local,ref.threshold,method,fixed);
    label = "Fabric anomaly score";
end
assertMask(mask,size(raw));
assert(~any(mask(~roi)),'Detection outside fabric ROI.');
result = struct('processed',processed,'score',score,'rawMask',rawMask,'mask',mask, ...
    'stats',analyzeDefects(mask),'runtimeSec',toc(timer),'method',char(method), ...
    'roi',roi,'scoreTitle',label,'version',ref.version,'threshold',ref.threshold);
end

function assertMask(mask, imageSize)
%ASSERTMASK Require one logical value per input pixel.

assert(islogical(mask) && isequal(size(mask), imageSize), ...
    'runDetection:InvalidMask', 'Masks must be logical and match the input height and width.');
end
