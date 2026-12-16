function testSelectedGui
% Compare actual desktop graphics and four entry points using dev scans only.
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'app'));
catalog = guiImageCatalog();
evaluation = catalog(~catalog.isReference,:);
assert(height(evaluation)==91 && all(evaluation.split=="dev"))
ids = ["0001_000_01","0032_019_02","0105_010_03","0089_002_01", ...
    "0102_010_03","0094_027_05","0016_006_02"];
assert(all(ismember(ids,evaluation.image_id)))
folder = fullfile(root,'results','metrics','r07_gui');
if ~isfolder(folder), mkdir(folder); end
app = fabricDefectApp();
cleanup = onCleanup(@() delete(app.figure));
assert(strcmp(app.roi.Enable,'off') && app.roi.Value)
refs = guiReferences(true);
methods = ["Baseline","Gabor","GLCM","Improved"];
for id = ids
    row = evaluation(evaluation.image_id==id,:);
    selected = app.selectImage(id);
    assert(~isempty(selected),app.status.Text)
    raw = imread(fullfile(root,row.image_path));
    gt = false(size(raw));
    if row.is_defective, gt = imread(fullfile(root,row.mask_path))>0; end
    allResults = app.compareAll();
    assert(all(~cellfun(@isempty,allResults)),app.status.Text)
    for k = 1:4
        method = lower(methods(k));
        app.method.Value = char(methods(k));
        one = app.runSelected();
        assert(~isempty(one),app.status.Text)
        assert(startsWith(app.methodDescription.Text,methods(k)))
        cfg = defaultConfig();
        cfg.general.fabricType = row.fabric_type;
        candidates = refs.(method);
        direct = runDetection(raw,method,cfg,candidates([candidates.fabricType]==row.fabric_type));
        cli = main(row.image_path,method);
        for item = {one,allResults{k},cli}
            assert(isequal(item{1}.mask,direct.mask) && isequaln(item{1}.stats,direct.stats))
            assert(isequaln(evaluateMetrics(item{1}.mask,gt),evaluateMetrics(direct.mask,gt)))
        end
        assert(isequal(string(app.singleAxes(3).Title.String),one.scoreTitle))
        mask = one.mask;
        checkColors(app.singleAxes(5),mask,false(size(mask)),false(size(mask)));
        checkColors(app.singleAxes(6),mask & ~gt,mask & gt,~mask & gt);
        checkColors(app.compareAxes(k+2),mask,false(size(mask)),false(size(mask)));
        save(fullfile(folder,method+"_"+id+".mat"),'mask');
        disp("GUI PASS "+method+" "+id)
    end
    drawnow
    if id=="0032_019_02" || id=="0102_010_03"
        exportapp(app.figure,fullfile(folder,id+".png"));
    end
end
end

function checkColors(ax,red,green,blue)
layer = ax.Children(1);
assert(isequal(layer.CData,255.*uint8(cat(3,red,green,blue))))
assert(isequal(layer.AlphaData,.5*double(red | green | blue)))
end
