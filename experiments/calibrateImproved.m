function improvedReference = calibrateImproved(cfg)
%CALIBRATEIMPROVED Per-fabric score thresholds from normal development images.
% Set cfg.improved.referenceImageIds to restrict the images. Without it all
% normal development images are used and the result is saved to
% results/calibration/improvedReference.mat (an existing file is preserved).

root = fileparts(fileparts(mfilename('fullpath')));
originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(root,'config'), fullfile(root,'src'));

file = fullfile(root,'dataset','manifest.csv');
opts = detectImportOptions(file,'Delimiter',',');
opts = setvartype(opts,{'image_id','image_path','fabric_type','split'},'string');
opts = setvartype(opts,'is_defective','double');
manifest = readtable(file,opts);
development = manifest(manifest.split == "dev",:);
normal = sortrows(development(development.is_defective == 0,:),'image_id');
subset = isfield(cfg.improved,'referenceImageIds');
if subset
    ids = string(cfg.improved.referenceImageIds(:));
    assert(~isempty(ids) && all(ismember(ids,normal.image_id)), 'calibrateImproved:InvalidSubset', ...
        'Reference IDs must be normal development IDs.');
    normal = normal(ismember(normal.image_id,ids),:);
end
q = cfg.improved.quantile;
validateattributes(q,{'numeric'},{'scalar','real','>',0,'<',1},mfilename,'quantile');
settings = rmfield(cfg.improved,intersect(fieldnames(cfg.improved),{'quantile','referenceImageIds'}));

fabrics = unique(development.fabric_type);
improvedReference = repmat(struct('fabricType',"",'improved',struct()),1,numel(fabrics));
for f = 1:numel(fabrics)
    images = normal(normal.fabric_type == fabrics(f),:);
    assert(height(images) > 0,'calibrateImproved:MissingNormalDevelopment', ...
        'Fabric %s has no normal development image.',fabrics(f));
    values = cell(height(images),1);
    for j = 1:height(images)
        I = preprocessImage(imread(fullfile(root,images.image_path(j))),cfg);
        [score,roi] = improvedScore(I,cfg);
        values{j} = single(score(roi));
    end
    pooled = sort(vertcat(values{:}));
    model = struct('threshold',double(pooled(ceil(q*numel(pooled)))),'quantile',q, ...
        'settings',settings,'preprocessing',cfg.preprocessing, ...
        'referenceImageIds',images.image_id,'pixelCount',numel(pooled));
    improvedReference(f).fabricType = fabrics(f);
    improvedReference(f).improved = model;
    fprintf('Fabric %s: %d normal images, threshold %.5f.\n',fabrics(f),height(images),model.threshold);
end

if ~subset
    folder = fullfile(root,'results','calibration');
    if ~isfolder(folder)
        mkdir(folder);
    end
    output = fullfile(folder,'improvedReference.mat');
    if ~isfile(output)
        save(output,'improvedReference');
    else
        fprintf('Existing improvedReference.mat preserved.\n');
    end
end
end
