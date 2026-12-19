function refs = selectedReferences(method,rows,root,useCache)
% Fit one selected detector from the seed-42 development normals.
method = string(method);
cfg = defaultConfig();
assert(all(rows.split=="dev" & ~rows.is_defective) && ...
    numel(unique(rows.image_id))==height(rows),'Invalid calibration membership.');
fabrics = unique(rows.fabric_type);
% Synthetic test fixtures have no calibration ID list.
membership = fullfile(root,'dataset','calibration_ids.csv');
if isfile(membership)
    frozen = readtable(membership,'Delimiter',',','ExpectedNumVariables',6, ...
        'ReadVariableNames',true,'TextType','string');
    assert(height(rows)==56 && isequal(sort(rows.image_id),sort(frozen.image_id)) && ...
        isequal(fabrics,compose("%02d",(0:6)')) && all(endsWith(rows.image_id,rows.fabric_type)), ...
        'selectedReferences:Membership','Expected the archived seed-42 normal development set.');
end
folder = fullfile(root,'results','calibration');
cache = fullfile(folder,method+"_r07b.mat");
settings = cfg.selected;
settings.method = method;
settings.members = rows(:,{'image_id','fabric_type','image_path'});
if useCache && isfile(cache)
    try
        saved = load(cache,'settings','refs');
        if isequaln(settings,saved.settings) && isequal([saved.refs.fabricType]',fabrics)
            for ref = reshape(saved.refs,1,[])
                ids = rows.image_id(rows.fabric_type==ref.fabricType);
                assert(isequal(ref.ids,ids) && ref.version==settings.(method) && ...
                    isfinite(ref.threshold) && isequal(ref.policy,cfg.selected))
                if method=="improved"
                    assert(isequal(ref.dualStrict.referenceIDs,ids) && ref.threshold==ref.dualStrict.hybrid.threshold)
                elseif method~="baseline"
                    channels = 4;
                    if method=="gabor", channels = 12; end
                    assert(numel(ref.model.center)==channels && all(isfinite(ref.model.center)) && ...
                        numel(ref.model.scale)==channels && all(ref.model.scale>0 & isfinite(ref.model.scale)))
                end
            end
            refs = saved.refs;
            return
        end
    catch
        % Incomplete or incompatible caches are rebuilt from the normals.
    end
end
restore = improvedDependencies(); %#ok<NASGU> Keep the path guard alive until return.
if method=="improved"
    refs = calibrateFinalImproved(rows,root);
end
for k = 1:numel(fabrics)
    group = rows(rows.fabric_type==fabrics(k),:);
    assert(height(group)==8,'Expected eight normal scans per fabric.');
    if method=="improved"
        refs(k).threshold = refs(k).dualStrict.hybrid.threshold;
    else
        [model,threshold] = fitFabric(group,method,root,cfg);
        refs(k).model = model;
        refs(k).threshold = threshold;
    end
    refs(k).fabricType = fabrics(k);
    refs(k).ids = group.image_id;
    refs(k).version = settings.(method);
    refs(k).policy = cfg.selected;
end
if useCache
    if ~isfolder(folder), mkdir(folder); end
    temporary = [tempname(folder) '.mat'];
    save(temporary,'refs','settings');
    movefile(temporary,cache,'f');
end
end

function [model,threshold] = fitFabric(rows,method,root,cfg)
features = cell(8,1);
samples = cell(8,1);
for j = 1:8
    raw = imread(fullfile(root,rows.image_path(j)));
    assert(ismatrix(raw) && isa(raw,'uint8'),'Expected grayscale uint8 calibration scans.');
    features{j} = selectedFeatures(raw,method,cfg);
    if method=="gabor"
        values = reshape(features{j},[],12);
        samples{j} = values(1:16:end,:);
    elseif method=="glcm"
        samples{j} = reshape(features{j}.values,[],4);
    end
end
model = struct();
if method~="baseline"
    data = vertcat(samples{:});
    scale = max(std(data,1,1),1e-6);
    if method=="gabor"
        model.center = mean(data,1);
        model.scale = scale;
    else
        model.center = median(data,1);
        model.scale = max(1.4826*median(abs(data-model.center),1),.15*scale+1e-6);
    end
end
peaks = zeros(8,1);
for j = 1:8
    score = selectedScore(features{j},method,model);
    low = 0;
    high = max(score,[],'all');
    for step = 1:11
        trial = (low+high)/2;
        if any(selectedMask(score,trial,method,cfg),'all')
            low = trial;
        else
            high = trial;
        end
    end
    peaks(j) = high;
end
threshold = max(peaks);
end
