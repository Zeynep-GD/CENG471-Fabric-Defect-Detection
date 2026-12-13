function refs = guiReferences(useROI,progressFcn)
%GUIREFERENCES Load or build GUI references for one ROI setting.
% progressFcn receives a fraction from 0 to 1 and an English status message.

if nargin < 2 || isempty(progressFcn)
    progressFcn = @(fraction,message) [];
end
root = fileparts(fileparts(mfilename('fullpath')));
originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(root,'config'), fullfile(root,'src'), fullfile(root,'experiments'));

catalog = guiImageCatalog();
referenceIds = sort(catalog.image_id(catalog.isReference));
cfg = defaultConfig();
cfg.general.useFabricROI = useROI;
cfg.gabor.useFabricROI = useROI;
settings = struct('useROI',useROI,'preprocessing',cfg.preprocessing, ...
    'gabor',cfg.gabor,'glcm',cfg.glcm,'improved',cfg.improved);
cfg.gabor.referenceImageIds = referenceIds;
cfg.glcm.referenceImageIds = referenceIds;
cfg.improved.referenceImageIds = referenceIds;

folder = fullfile(root,'results','calibration');
filename = 'guiReferences_full.mat';
if useROI
    filename = 'guiReferences_roi.mat';
end
cache = fullfile(folder,filename);
if isfile(cache)
    try
        saved = load(cache,'refs','referenceIds','settings');
        if all(isfield(saved,{'refs','referenceIds','settings'})) && ...
                isequal(saved.referenceIds,referenceIds) && isequaln(saved.settings,settings) && ...
                all(isfield(saved.refs,{'gabor','glcm','improved'}))
            refs = saved.refs;
            return;
        end
    catch
        % Rebuild a cache that cannot be read.
    end
end

progressFcn(0,'Checking development reference images...');
for referencePath = reshape(catalog.image_path(catalog.isReference),1,[])
    info = guiResolveImage(fullfile(root,referencePath));
    assert(info.allowed,'guiReferences:InvalidReferenceImage','%s',info.reason);
end
progressFcn(0.1,'Building Gabor references...');
refs.gabor = calibrateGabor(cfg);
progressFcn(0.4,'Building GLCM references...');
refs.glcm = calibrateGLCM(cfg);
progressFcn(0.7,'Building Improved references...');
refs.improved = calibrateImproved(cfg);
if ~isfolder(folder)
    mkdir(folder);
end
temporary = [tempname(folder) '.mat'];
removeTemporary = onCleanup(@() deleteTemporary(temporary));
save(temporary,'refs','referenceIds','settings');
[ok,message] = movefile(temporary,cache,'f');
assert(ok,'guiReferences:SaveFailed','Could not save GUI references. %s',message);
progressFcn(1,'References ready.');
end

function deleteTemporary(file)
if isfile(file)
    delete(file);
end
end
