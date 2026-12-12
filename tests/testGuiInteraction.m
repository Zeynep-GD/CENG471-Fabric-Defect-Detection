function testGuiInteraction()
%TESTGUIINTERACTION Drive every control with real UI gestures (opens a window).
% testGui calls the app functions directly; this test clicks the controls, so
% broken callbacks are found. The file dialog is replaced by a temporary stub.

root = fileparts(fileparts(mfilename('fullpath')));
originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(root,'app'),fullfile(root,'config'),fullfile(root,'src'));

stubFolder = tempname;
mkdir(stubFolder);
removeStub = onCleanup(@() rmdir(stubFolder,'s'));
writelines(["function [name,folder] = uigetfile(varargin)", ...
    "[f,n,e] = fileparts(char(getappdata(groot,'guiTestFile')));", ...
    "name = [n e]; folder = f;", "end"], fullfile(stubFolder,'uigetfile.m'));
warningState = warning('off','MATLAB:dispatcher:nameConflict');
restoreWarning = onCleanup(@() warning(warningState));
addpath(stubFolder,'-begin');
removeData = onCleanup(@() setappdata(groot,'guiTestFile',[]));

test = matlab.uitest.TestCase.forInteractiveUse;
app = fabricDefectApp();
closeApp = onCleanup(@() delete(app.figure));

% Image list: the control that failed for the user.
test.choose(app.imageList,8);
chosen = string(app.imageList.Value);
assert(contains(app.status.Text,chosen),'List selection did not load %s: %s',chosen,app.status.Text);

% Filters.
test.choose(app.filter,'Defective');
assert(all(contains(app.imageList.Items,'defective')));
test.choose(app.filter,'Normal');
assert(all(contains(app.imageList.Items,'normal')));
test.choose(app.filter,'All');
test.choose(app.fabric,'02');
assert(all(contains(app.imageList.Items,'| 02 |')));
test.choose(app.fabric,'All');
test.choose(app.filter,'Defective');
test.choose(app.imageList,2);
assert(contains(app.status.Text,string(app.imageList.Value)));

% Run each method and the comparison.
methods = ["Baseline","Gabor","GLCM","Improved"];
for name = methods
    test.choose(app.method,char(name));
    assert(startsWith(app.methodDescription.Text,name));
    assert(isempty(app.singleMetrics.Data));
    test.press(app.runButton);
    assert(size(app.singleMetrics.Data,1) == 1,'%s Run failed: %s',name,app.status.Text);
    assert(strcmp(app.openFullFigureButton.Enable,'on'));
end
assert(contains(app.methodDescription.Text,'its own fabric ROI'));
assert(contains(app.methodDescription.Text,'checkbox does not apply'));
original = findobj(app.singleAxes(1),'Type','image');
preprocessed = findobj(app.singleAxes(2),'Type','image');
assert(isequal(preprocessed.CData,preprocessImage(original.CData,defaultConfig())));
test.press(app.compareButton);
assert(isequal(string(app.compareMetrics.Data(:,1)),methods.'),'Compare failed: %s',app.status.Text);
assert(all(cellfun(@isnumeric,app.compareMetrics.Data(:,2))));
overlays = app.compareAxes(end-numel(methods)+1:end);
for k = 1:numel(methods)
    assert(string(overlays(k).Title.String) == methods(k) + " overlay");
    assert(numel(findobj(overlays(k),'Type','image')) == 2);
end
improvedAlpha = overlays(end).Children(1).AlphaData;
test.choose(app.tabs,'Single Method');
test.choose(app.tabs,'Compare Methods');

% Full figure.
before = findall(groot,'Type','figure');
test.press(app.openFullFigureButton);
opened = setdiff(findall(groot,'Type','figure'),before);
assert(isscalar(opened),'Open full figure failed: %s',app.status.Text);
delete(opened);

% Reset zoom restores the full width in both tabs.
app.compareAxes(1).XLim = [100 600];
test.press(app.resetZoomButton);
assert(app.compareAxes(end).XLim(2) > 4000);

% Zoom buttons move every strip together and stop at the full image.
test.press(app.zoomInButton);
assert(abs(diff(app.compareAxes(end).XLim) - 2048) < 1,'Zoom in failed.');
test.press(app.zoomOutButton);
test.press(app.zoomOutButton);
assert(abs(diff(app.compareAxes(end).XLim) - 4096) < 1,'Zoom out failed.');

% ROI checkbox clears old results and still runs.
test.choose(app.roi,true);
assert(isempty(app.compareMetrics.Data));
test.press(app.compareButton);
assert(isequal(string(app.compareMetrics.Data(:,1)),methods.'),'Compare with ROI failed: %s',app.status.Text);
assert(all(cellfun(@isnumeric,app.compareMetrics.Data(:,2))));
assert(isequal(overlays(end).Children(1).AlphaData,improvedAlpha));
test.choose(app.roi,false);

% Source dropdown and Open file with an external image.
test.choose(app.source,'External file');
assert(strcmp(app.imageList.Enable,'off') && isempty(app.compareMetrics.Data));
external = [tempname '.png'];
imwrite(uint8(randi(255,64,256)),external);
removeExternal = onCleanup(@() delete(external));
setappdata(groot,'guiTestFile',external);
test.press(app.openFileButton);
assert(contains(app.status.Text,'No reference'),app.status.Text); % Improved is still selected.
test.press(app.runButton);
assert(contains(app.status.Text,'No reference') && isempty(app.singleMetrics.Data));
test.choose(app.method,'Baseline');
test.press(app.runButton);
assert(size(app.singleMetrics.Data,1) == 1,app.status.Text);

% A held-out test file is refused with a dialog.
opts = detectImportOptions(fullfile(root,'dataset','manifest.csv'),'Delimiter',',');
opts = setvartype(opts,{'image_path','split'},'string');
manifest = readtable(fullfile(root,'dataset','manifest.csv'),opts);
setappdata(groot,'guiTestFile',fullfile(root,manifest.image_path(find(manifest.split == "test",1))));
test.press(app.openFileButton);
assert(contains(app.status.Text,'Held-out'),app.status.Text);
test.dismissDialog('uialert',app.figure);

% Back to the dataset.
test.choose(app.source,'Development dataset');
assert(strcmp(app.imageList.Enable,'on'));
test.press(app.runButton);
assert(size(app.singleMetrics.Data,1) == 1,app.status.Text);

disp('GUI interaction checks passed.');
end
