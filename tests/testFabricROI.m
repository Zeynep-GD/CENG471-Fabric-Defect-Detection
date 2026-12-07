function testFabricROI()
%TESTFABRICROI Check that only confident side plateaus are excluded.

root = fileparts(fileparts(mfilename('fullpath')));
oldPath = path;
restorePath = onCleanup(@() path(oldPath));
addpath(fullfile(root,'src'),fullfile(root,'config'));
cfg = defaultConfig();
[x,y] = meshgrid(1:100,1:48);
texture = 0.5 + 0.12*sin(x/2+y/3);
roi = detectFabricROI(texture,cfg);
assert(islogical(roi) && isequal(size(roi),size(texture)) && all(roi(:)));

withBorders = texture;
withBorders(:,1:22) = 1;
withBorders(:,85:end) = 0;
withBorders(16:33,45:59) = 0.5; % A solid interior defect is still fabric.
roi = detectFabricROI(withBorders,cfg);
assert(~any(roi(:,1:22),'all') && ~any(roi(:,85:end),'all'));
assert(all(roi(:,23:84),'all'));
assert(all(roi(16:33,45:59),'all'));

uniform = detectFabricROI(0.6*ones(35,70),cfg);
assert(isequal(uniform,true(35,70)));
uncertain = texture;
uncertain(:,1:5) = 1; % Too narrow to distinguish reliably from a selvage.
assert(all(detectFabricROI(uncertain,cfg),'all'));
ambiguous = texture;
ambiguous(:,1:60) = 1;
assert(all(detectFabricROI(ambiguous,cfg),'all'));
disp('Fabric ROI checks passed.');
end
