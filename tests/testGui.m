function testGui()
%TESTGUI Check development-only selection and the hidden app workflow.

root = fileparts(fileparts(mfilename('fullpath')));
originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(root,'app'),fullfile(root,'config'),fullfile(root,'src'));

manifestPath = fullfile(root,'dataset','manifest.csv');
opts = detectImportOptions(manifestPath,'Delimiter',',');
opts = setvartype(opts,{'image_id','image_path','split'},'string');
manifest = readtable(manifestPath,opts);
catalog = guiImageCatalog();
assert(all(catalog.split == "dev"));
assert(isequal(sort(catalog.image_id),sort(manifest.image_id(manifest.split == "dev"))));
assert(islogical(catalog.isReference) && all(catalog.is_defective(catalog.isReference) == 0));
for fabric = reshape(compose('%02d',0:6),1,[])
    assert(nnz(catalog.isReference & catalog.fabric_type == fabric) == 8);
end

testPath = fullfile(root,manifest.image_path(find(manifest.split == "test",1)));
heldOut = guiResolveImage(testPath);
assert(~heldOut.allowed && contains(heldOut.reason,'test'));
renamed = [tempname '.png'];
removeRenamed = onCleanup(@() deleteIfPresent(renamed));
assert(copyfile(testPath,renamed));
heldOut = guiResolveImage(renamed);
assert(~heldOut.allowed && contains(heldOut.reason,'test'));

row = catalog(find(catalog.is_defective,1),:);
devPath = fullfile(root,row.image_path);
dev = guiResolveImage(devPath);
assert(dev.allowed && dev.isDataset && dev.isDefective && isfile(dev.gtPath));
assert(dev.imageId == row.image_id && dev.fabricType == row.fabric_type);
devCopy = [tempname '.png'];
removeDevCopy = onCleanup(@() deleteIfPresent(devCopy));
assert(copyfile(devPath,devCopy));
copy = guiResolveImage(devCopy);
assert(copy.allowed && copy.isDataset && copy.imageId == dev.imageId && copy.gtPath == dev.gtPath);
assert(~guiResolveImage(dev.gtPath).allowed);

externalPath = [tempname '.png'];
removeExternal = onCleanup(@() deleteIfPresent(externalPath));
imwrite(zeros(31,45,'uint8'),externalPath);
external = guiResolveImage(externalPath);
assert(external.allowed && ~external.isDataset && external.fabricType == "" && external.gtPath == "");

app = fabricDefectApp('Visible','off');
closeApp = onCleanup(@() delete(app.figure));
assert(strcmp(app.figure.Visible,'off'));
methods = ["Baseline","Gabor","GLCM","Improved"];
assert(isequal(string(app.method.Items),methods));
assert(numel(app.compareAxes) == numel(methods) + 2);
app.selectImage(dev.imageId);
result = app.runSelected();
refs = guiReferences(true,[],"baseline");
ref = refs.baseline([refs.baseline.fabricType]==dev.fabricType);
direct = runDetection(imread(devPath),'baseline',defaultConfig(),ref);
assert(~isempty(result),app.status.Text);
assert(result.stats.totalAreaPx == direct.stats.totalAreaPx);
assert(app.singleMetrics.Data{1,1} == direct.stats.totalAreaPx);

app.selectImage(externalPath);
assert(isempty(app.singleMetrics.Data) && isempty(app.compareMetrics.Data));
assert(isequal(app.singleAxes(end).XLim,[0.5 45.5]));
assert(isequal(app.compareAxes(end).YLim,[0.5 31.5]));
message = "No reference for this fabric. Select a supported development scan.";
for name = methods
    app.method.Value = char(name);
    assert(isempty(app.runSelected()));
    assert(string(app.status.Text) == message);
end
compared = app.compareAll();
assert(numel(compared) == numel(methods));
assert(all(cellfun(@isempty,compared)));
data = app.compareMetrics.Data;
assert(isequal(string(data(:,1)),methods.'));
assert(all(string(data(:,end)) == message));
qualityColumns = ismember(app.compareMetrics.ColumnName,{'Precision','Recall','F1','IoU'});
assert(all(string(data(1,qualityColumns)) == "n/a"));
disp('GUI checks passed.');
end

function deleteIfPresent(file)
if isfile(file)
    delete(file);
end
end
