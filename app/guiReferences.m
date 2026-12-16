function refs = guiReferences(~,progressFcn,methods)
% The selected ROI is mandatory. The first argument preserves the GUI API.
if nargin<2 || isempty(progressFcn), progressFcn = @(fraction,message) []; end
if nargin<3, methods = ["baseline","gabor","glcm","improved"]; end
root = fileparts(fileparts(mfilename('fullpath')));
oldPath = path;
restore = onCleanup(@() path(oldPath));
addpath(fullfile(root,'src'),fullfile(root,'config'),fullfile(root,'experiments'));
catalog = guiImageCatalog();
rows = catalog(catalog.isReference,:);
for k = 1:numel(methods)
    method = methods(k);
    progressFcn((k-1)/numel(methods),"Loading calibrated "+method+" references...");
    refs.(method) = selectedReferences(method,rows,root,true);
end
progressFcn(1,'References ready.');
end
