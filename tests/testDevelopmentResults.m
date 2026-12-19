function testDevelopmentResults
%TESTDEVELOPMENTRESULTS Reproduce the recorded development results of all four methods.
% Recalibrates from the 56 development normals and runs the other 91 development
% images. Held-out images are never read.

root = fileparts(fileparts(mfilename('fullpath')));
originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(root,'app'),fullfile(root,'config'),fullfile(root,'src'),fullfile(root,'experiments'));
catalog = guiImageCatalog();
calibration = catalog(catalog.isReference,:);
rows = catalog(~catalog.isReference,:);
assert(height(calibration)==56 && height(rows)==91 && all(catalog.split=="dev"))
folder = fullfile(root,'results','development');
recorded = readCsv(fullfile(folder,'per_image.csv'),{'image_id','method','fabric_type'});
thresholds = readCsv(fullfile(folder,'references_thresholds.csv'),{'method','fabric_type','version'});
assert(height(recorded)==364 && height(thresholds)==28)
cfg = defaultConfig();
for method = ["baseline","gabor","glcm","improved"]
    refs = selectedReferences(method,calibration,root,false);
    for ref = reshape(refs,1,[])
        row = thresholds(thresholds.method==method & thresholds.fabric_type==ref.fabricType,:);
        assert(row.version==ref.version && abs(row.threshold-double(ref.threshold))<=1e-12*row.threshold, ...
            'Threshold changed: %s fabric %s',method,ref.fabricType)
    end
    for j = 1:height(rows)
        item = rows(j,:);
        raw = imread(fullfile(root,item.image_path));
        cfg.general.fabricType = item.fabric_type;
        result = runDetection(raw,method,cfg,refs([refs.fabricType]==item.fabric_type));
        gt = false(size(result.mask));
        if item.is_defective
            gt = imread(fullfile(root,item.mask_path))>0;
        end
        m = evaluateMetrics(result.mask,gt);
        row = recorded(recorded.method==method & recorded.image_id==item.image_id,:);
        assert(isequal([m.TP m.FP m.FN m.TN result.stats.totalAreaPx result.stats.count], ...
            [row.TP row.FP row.FN row.TN row.predictedPx row.componentCount]), ...
            'Result changed: %s %s',method,item.image_id)
    end
    disp("PASS "+method+" (91 development images)")
end
end

function rows = readCsv(file,stringColumns)
options = detectImportOptions(file,'Delimiter',',');
rows = readtable(file,setvartype(options,stringColumns,'string'));
end
