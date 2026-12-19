function testRunDetection()
%TESTRUNDETECTION Check the single-image workflow and its figure on a synthetic scan.

repoRoot = fileparts(fileparts(mfilename('fullpath')));
originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(repoRoot,'src'),fullfile(repoRoot,'config'),fullfile(repoRoot,'experiments'));
cfg = defaultConfig();

raw = repmat(uint8(120),64,256);
gt = false(size(raw));
gt(25:36,120:135) = true;
raw(gt) = 220;
raw(8,60) = 220; % A single bright pixel must not survive the cleanup.
ref = struct('version',cfg.selected.baseline,'policy',cfg.selected,'fabricType',"01", ...
    'ids',compose("n%d",(1:8)'),'threshold',0.05,'model',struct());
result = runDetection(raw,'baseline',cfg,ref);
assert(isequal(fieldnames(result),{'processed';'score';'rawMask';'mask';'stats'; ...
    'runtimeSec';'method';'roi';'scoreTitle';'version';'threshold'}));
assert(strcmp(result.method,'baseline') && result.version == "baseline_cal20");
assert(isscalar(result.runtimeSec) && isfinite(result.runtimeSec) && result.runtimeSec >= 0);
assert(isequal(size(result.processed),size(result.score),size(result.rawMask), ...
    size(result.mask),size(raw)));
assert(islogical(result.rawMask) && islogical(result.mask));
assert(result.mask(30,128) && result.rawMask(8,60) && ~result.mask(8,60));
assert(isequal(result.stats,analyzeDefects(result.mask)));
assert(~any(result.mask(~result.roi)));

for method = {'Baseline',["baseline" "gabor"],'improved_legacy',missing,5}
    assertRejects(@() runDetection(raw,method{1},cfg,ref),'runDetection:InvalidMethod');
end

originalVisibility = get(groot,'DefaultFigureVisible');
restoreVisibility = onCleanup(@() set(groot,'DefaultFigureVisible',originalVisibility));
set(groot,'DefaultFigureVisible','off');
checkVisualization(raw,result,[],6);
checkVisualization(raw,result,gt,8);
result.mask(:) = false;
checkVisualization(raw,result,false(size(raw)),8);
disp('runDetection checks passed.');
end

function assertRejects(operation,expectedIdentifier)
%ASSERTREJECTS Require a specific error identifier.

try
    operation();
catch exception
    assert(strcmp(exception.identifier,expectedIdentifier),exception.message);
    return;
end
error('testRunDetection:ExpectedError','An invalid input was accepted.');
end

function checkVisualization(raw,result,gt,panelCount)
%CHECKVISUALIZATION Count panels in the invisible figure and close it.

visualizeResults(raw,result,gt);
fig = get(groot,'CurrentFigure');
closeFigure = onCleanup(@() close(fig));
assert(strcmp(fig.Visible,'off'));
assert(numel(findall(fig,'Type','axes')) == panelCount);
end
