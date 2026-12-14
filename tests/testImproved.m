function testImproved()
%TESTIMPROVED Synthetic checks for the improved detector and the GLCM ROI fix.

root = fileparts(fileparts(mfilename('fullpath')));
originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(root,'config'), fullfile(root,'src'), fullfile(root,'experiments'));
cfg = defaultConfig();

% Textured fabric with a bright background strip on the left and a small dark spot.
rng(1,'twister');
I = 0.5 + 0.03*randn(256,2048);
I(:,1:192) = 0.95;
normal = min(max(I,0),1);
spot = normal;
spot(100:108,1200:1208) = 0.1;

roi = detectFabricROIv2(normal,cfg);
assert(~any(roi(:,1:192),'all'),'Background strip was not removed.');
assert(all(roi(:,300:end),'all'),'Fabric was removed.');
roiFlat = detectFabricROIv2(0.5 + 0.03*randn(256,2048),cfg);
assert(all(roiFlat,'all'),'A uniform texture must be kept whole.');

[score,~] = improvedScore(normal,cfg);
model = struct('threshold',prctileValue(score(roi),0.9999), ...
    'settings',rmfield(cfg.improved,'quantile'),'preprocessing',cfg.preprocessing);
ref = struct('improved',model);
[mask,score] = detectImproved(spot,cfg,ref);
assert(islogical(mask) && isequal(size(mask),size(spot)) && isequal(size(score),size(spot)));
assert(any(mask(95:113,1195:1213),'all'),'The spot was not detected.');
assert(~any(mask(:,1:192),'all'),'Detections outside the ROI.');
result = runDetection(uint8(255*spot),'improved_legacy',cfg,ref);
assert(result.stats.count >= 1 && strcmp(result.method,'improved_legacy'));

bad = cfg;
bad.improved.sigmaPx = [1 4];
assertError(@() detectImproved(spot,bad,ref),'detectImproved:IncompatibleSettings');
assertError(@() detectImproved(spot,cfg,[]),'detectImproved:MissingReference');

disp('Improved detector checks passed.');
end

function value = prctileValue(x,q)
x = sort(x);
value = x(ceil(q*numel(x)));
end

function assertError(action,identifier)
try
    action();
catch exception
    assert(strcmp(exception.identifier,identifier),exception.message);
    return;
end
error('testImproved:NoError','Expected %s.',identifier);
end
