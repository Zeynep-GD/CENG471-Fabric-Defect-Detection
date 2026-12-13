function catalog = guiImageCatalog()
%GUIIMAGECATALOG List development images and mark calibration normals.

root = fileparts(fileparts(mfilename('fullpath')));
originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(root,'config'), fullfile(root,'experiments'));

file = fullfile(root,'dataset','manifest.csv');
opts = detectImportOptions(file,'Delimiter',',');
opts = setvartype(opts,{'image_id','image_path','mask_path','fabric_type','split'},'string');
opts = setvartype(opts,'is_defective','double');
catalog = readtable(file,opts);
catalog = catalog(catalog.split == "dev",:);
cfg = defaultConfig();
references = splitGaborDevelopment(catalog,cfg.experiment.randomSeed);
catalog.isReference = ismember(catalog.image_id,references.image_id);
end
