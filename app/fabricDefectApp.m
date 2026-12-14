function app = fabricDefectApp(varargin)
%FABRICDEFECTAPP Inspect and compare fabric detectors on development images.

parser = inputParser;
addParameter(parser,'Visible','on');
parse(parser,varargin{:});
visibility = validatestring(parser.Results.Visible,{'on','off'});
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'config'), fullfile(root,'src'), fullfile(root,'experiments'), fullfile(root,'app'));

methods = ["Baseline","Gabor","GLCM","Improved"];
methodDescriptions = ["Baseline flags pixels that differ in brightness from their neighbors.", ...
    "Gabor compares textures at different scales and directions with normal fabric.", ...
    "GLCM flags patterns of neighboring shades that are unusual for the fabric.", ...
    "Improved uses Fourier, DoG and weave repetition in its own fabric ROI. The checkbox does not apply."];
methodCount = numel(methods);
needsReference = methods ~= "Baseline";
sources = ["Development dataset","External file"];
noReference = "No reference for this fabric. Only Baseline is available for an unrecognized image.";
referenceNote = "This image helped build the normal references. Its result is optimistic.";
improvedRefs = [];
catalog = table();
info = [];
raw = [];
gt = [];
results = cell(1,methodCount);

fig = uifigure('Name','Fabric defect detection','Position',[80 80 1110 780],'Visible','off');
layout = uigridlayout(fig,[1 2],'ColumnWidth',{265,'1x'});
panel = uipanel(layout);
left = uigridlayout(panel,[18 1]);
left.RowHeight = {18,25,26,18,25,18,25,'1x',18,25,48,24,27,27,27,27,27,92};
left.RowSpacing = 4;
uilabel(left,'Text','Source');
source = uidropdown(left,'Items',cellstr(sources),'ValueChangedFcn',@(~,~) refreshList());
openFileButton = uibutton(left,'Text','Open file...','ButtonPushedFcn',@(~,~) openFile());
uilabel(left,'Text','Filter');
filter = uidropdown(left,'Items',{'All','Defective','Normal'}, ...
    'ValueChangedFcn',@(~,~) refreshList());
uilabel(left,'Text','Fabric');
fabric = uidropdown(left,'Items',[{'All'},reshape(cellstr(compose('%02d',0:6)),1,[])], ...
    'ValueChangedFcn',@(~,~) refreshList());
list = uilistbox(left,'Items',{},'ValueChangedFcn',@(src,~) selectImage(src.Value));
uilabel(left,'Text','Method');
method = uidropdown(left,'Items',cellstr(methods),'ValueChangedFcn',@(~,~) methodChanged());
methodDescription = uilabel(left,'Text',methodDescriptions(methods == method.Value), ...
    'WordWrap','on','VerticalAlignment','top');
roi = uicheckbox(left,'Text','Fabric ROI','Value',false,'ValueChangedFcn',@(~,~) roiChanged());
runButton = uibutton(left,'Text','Run','ButtonPushedFcn',@(~,~) runSelected());
compareButton = uibutton(left,'Text','Compare all','ButtonPushedFcn',@(~,~) compareAll());
zoomRow = uigridlayout(left,[1 2],'Padding',[0 0 0 0],'ColumnSpacing',4);
zoomInButton = uibutton(zoomRow,'Text','Zoom in','ButtonPushedFcn',@(~,~) zoomBy(0.5));
zoomOutButton = uibutton(zoomRow,'Text','Zoom out','ButtonPushedFcn',@(~,~) zoomBy(2));
resetButton = uibutton(left,'Text','Reset zoom','ButtonPushedFcn',@(~,~) resetZoom());
fullButton = uibutton(left,'Text','Open full figure','Enable','off', ...
    'ButtonPushedFcn',@(~,~) openFullFigure());
status = uilabel(left,'WordWrap','on','VerticalAlignment','top');

tabs = uitabgroup(layout);
columns = {'Defect area (px)','Area (%)','Region count','Runtime (s)','Precision','Recall','F1','IoU'};
compareColumns = [{'Method'},columns,{'Reason'}];
metricColumns = 2:(numel(compareColumns)-1);
singleTitles = ["Original","Preprocessed","Score map","Defect mask","Defect overlay", ...
    "Ground truth comparison (TP green, FP red, FN blue)"];
compareContextTitles = ["Original","Ground truth"];
compareTitles = [compareContextTitles,methods + " overlay"];
overlayIndices = numel(compareContextTitles) + (1:methodCount);
[singleTab,singleAxes,singleMetrics] = imageTab(tabs,'Single Method',singleTitles,columns,56);
[compareTab,compareAxes,compareMetrics] = imageTab(tabs,'Compare Methods',compareTitles, ...
    compareColumns,40 + 25 * methodCount);
compareGrid = compareAxes(1).Parent;
compareGrid.Scrollable = 'on';

app = struct('figure',fig,'source',source,'openFileButton',openFileButton,'filter',filter, ...
    'fabric',fabric,'imageList',list,'method',method,'roi',roi,'runButton',runButton, ...
    'compareButton',compareButton,'zoomInButton',zoomInButton,'zoomOutButton',zoomOutButton,'resetZoomButton',resetButton,'openFullFigureButton',fullButton, ...
    'status',status,'methodDescription',methodDescription,'tabs',tabs, ...
    'singleAxes',singleAxes,'compareAxes',compareAxes, ...
    'singleMetrics',singleMetrics,'compareMetrics',compareMetrics, ...
    'selectImage',@selectImage,'runSelected',@runSelected,'compareAll',@compareAll);
fig.Visible = visibility;
try
    catalog = guiImageCatalog();
    refreshList();
catch exception
    showError(exception.message);
end

    function refreshList()
        try
            if source.Value == sources(2)
                setDatasetControls(false);
                clearSelection();
                setStatus('Click Open file to choose an image.');
                return;
            end
            wasEnabled = strcmp(list.Enable,'on');
            setDatasetControls(true);
            rows = catalog;
            switch filter.Value
                case 'Defective'
                    rows = rows(rows.is_defective == 1,:);
                case 'Normal'
                    rows = rows(rows.is_defective == 0,:);
            end
            if ~strcmp(fabric.Value,'All')
                rows = rows(rows.fabric_type == string(fabric.Value),:);
            end
            labels = repmat("normal",height(rows),1);
            labels(logical(rows.is_defective)) = "defective";
            labels(rows.isReference) = labels(rows.isReference) + " [reference]";
            list.ItemsData = {};
            list.Items = cellstr(rows.image_id + " | " + rows.fabric_type + " | " + labels);
            list.ItemsData = cellstr(rows.image_id);
            if isempty(rows)
                clearSelection();
                setStatus('No development images match these filters.');
            elseif wasEnabled && ~isempty(info) && any(info.imageId == rows.image_id)
                list.Value = char(info.imageId);
            else
                selectImage(rows.image_id(1));
            end
        catch exception
            showError(exception.message);
        end
    end

    function setDatasetControls(enabled)
        filter.Enable = enabled;
        fabric.Enable = enabled;
        list.Enable = enabled;
    end

    function openFile()
        try
            [name,folder] = uigetfile({'*.png;*.jpg;*.jpeg;*.tif;*.tiff;*.bmp;*.gif','Image files'; ...
                '*.*','All files'},'Open fabric image');
            if ~isequal(name,0)
                selectImage(fullfile(folder,name));
            end
        catch exception
            showError(exception.message);
        end
    end

    function selected = selectImage(imageIdOrFilePath)
        selected = [];
        try
            clearSelection();
            key = string(imageIdOrFilePath);
            row = find(catalog.image_id == key,1);
            refreshListItems = false;
            filePath = key;
            if isempty(row)
                source.Value = char(sources(2));
                setDatasetControls(false);
            else
                source.Value = char(sources(1));
                setDatasetControls(true);
                filePath = fullfile(root,catalog.image_path(row));
                if ~any(string(list.ItemsData) == key)
                    filter.Value = 'All';
                    fabric.Value = 'All';
                    refreshListItems = true;
                else
                    list.Value = char(key);
                end
            end

            candidate = guiResolveImage(filePath);
            if ~candidate.allowed
                showError(candidate.reason);
                return;
            end
            [imageData,map] = imread(candidate.imagePath);
            if ~isempty(map)
                imageData = ind2rgb(imageData,map);
            end
            truth = [];
            if candidate.gtPath ~= ""
                truth = logical(imread(candidate.gtPath));
            elseif candidate.isDataset && ~candidate.isDefective
                truth = false(size(imageData,1),size(imageData,2));
            end
            info = candidate;
            raw = imageData;
            gt = truth;
            if refreshListItems
                refreshList();
            end
            clearSingle();
            showOriginals();
            resetZoom();
            setReadyStatus();
            selected = info;
        catch exception
            clearSelection();
            showError(exception.message);
        end
    end

    function clearSelection()
        info = [];
        raw = [];
        gt = [];
        clearResults();
    end

    function clearResults()
        results = cell(1,methodCount);
        clearSingle();
        clearImages(compareAxes,compareTitles);
        compareMetrics.Data = cell(0,numel(compareColumns));
        showOriginals();
        updateFullButton();
    end

    function clearSingle()
        clearImages(singleAxes,singleTitles);
        singleMetrics.Data = cell(0,numel(columns));
        if ~isempty(raw)
            drawImage(singleAxes(1),raw);
            if isempty(gt)
                title(singleAxes(6),'No ground truth');
            end
        end
    end

    function showOriginals()
        if isempty(raw)
            return;
        end
        drawImage(compareAxes(1),raw);
        if isempty(gt)
            title(compareAxes(2),'No ground truth');
        else
            drawImage(compareAxes(2),gt);
        end
    end

    function methodChanged()
        methodDescription.Text = methodDescriptions(methods == method.Value);
        clearSingle();
        updateFullButton();
        setReadyStatus();
    end

    function roiChanged()
        clearResults();
        setReadyStatus();
    end

    function setReadyStatus()
        if isempty(info)
            setStatus('Choose an image to run detection.');
        elseif info.fabricType == "" && needsReference(methods == method.Value)
            setStatus(noReference);
        elseif info.isDataset
            setStatus("Ready to run " + info.imageId + " (fabric " + info.fabricType + ").");
        else
            setStatus('External image ready for Baseline.');
        end
    end

    function result = runSelected()
        outputs = runMethods(find(methods == method.Value),false);
        result = outputs{1};
    end

    function outputs = compareAll()
        outputs = runMethods(1:methodCount,true);
    end


    function outputs = runMethods(indices,comparing)
        outputs = cell(size(indices));
        try
            if isempty(info)
                setStatus('Choose an image to run detection.');
                return;
            end
            if comparing
                tabs.SelectedTab = compareTab;
                clearImages(compareAxes(overlayIndices),compareTitles(overlayIndices));
                compareMetrics.Data = cell(0,numel(compareColumns));
            else
                tabs.SelectedTab = singleTab;
                clearSingle();
            end
            results(indices) = {[]};
            updateFullButton();
            setStatus('Running detection...');
            drawnow limitrate nocallbacks;

            cfg = defaultConfig();
            cfg.gabor.useFabricROI = roi.Value;
            refs = [];
            referenceError = [];
            if any(ismember(methods(indices),["Gabor","GLCM"])) && info.fabricType ~= ""
                try
                    refs = loadReferences(roi.Value);
                catch exception
                    referenceError = exception;
                end
            end
            data = cell(numel(indices),numel(compareColumns));
            errors = strings(0,1);
            for j = 1:numel(indices)
                k = indices(j);
                name = methods(k);
                overlayAx = compareAxes(overlayIndices(k));
                reason = "";
                values = repmat({'n/a'},1,numel(columns));
                if needsReference(k) && info.fabricType == ""
                    reason = noReference;
                else
                    try
                        ref = [];
                        detector = lower(name);
                        if detector == "improved"
                            if isempty(improvedRefs)
                                setStatus('Building Improved references from normal development images...');
                                drawnow limitrate nocallbacks
                                improvedRefs = calibrateFinalImproved(catalog(catalog.isReference,:),root);
                            end
                            ref = improvedRefs(string({improvedRefs.fabricType}) == info.fabricType);
                        elseif needsReference(k)
                            if ~isempty(referenceError)
                                rethrow(referenceError);
                            end
                            matches = refs.(detector);
                            ref = matches(string({matches.fabricType}) == info.fabricType);
                        end
                        cfg.general.useFabricROI = roi.Value && detector ~= "improved";
                        result = runDetection(raw,detector,cfg,ref);
                        if comparing
                            drawOverlay(overlayAx,raw,result.mask);
                        else
                            showSingle(result);
                        end
                        values = metricsRow(result,gt);
                        outputs{j} = result;
                        results{k} = result;
                    catch exception
                        reason = string(exception.message);
                        errors(end+1,1) = name + " - " + reason; %#ok<AGROW>
                        if comparing
                            cla(overlayAx);
                        else
                            clearSingle();
                        end
                    end
                end
                if comparing && reason ~= ""
                    title(overlayAx,name + " unavailable");
                end
                data(j,:) = [{char(name)},values,{char(reason)}];
            end
            if comparing
                compareMetrics.Data = data;
            elseif ~isempty(outputs{1})
                singleMetrics.Data = data(:,metricColumns);
            end
            updateFullButton();
            if ~isempty(errors)
                showError(join(errors,newline));
            elseif any(string(data(:,end)) == noReference)
                setStatus(noReference);
            else
                setStatus('Detection complete.');
            end
        catch exception
            showError(exception.message);
        end
    end

    function refs = loadReferences(useROI)
        dialog = [];
        try
            refs = guiReferences(useROI,@updateProgress);
        catch exception
            finishProgress();
            rethrow(exception);
        end
        finishProgress();

        function updateProgress(fraction,message)
            if strcmp(fig.Visible,'off')
                return;
            end
            if isempty(dialog)
                dialog = uiprogressdlg(fig,'Title','Building references');
            end
            dialog.Value = fraction;
            dialog.Message = message;
            drawnow limitrate nocallbacks;
        end

        function finishProgress()
            if ~isempty(dialog) && isvalid(dialog)
                close(dialog);
            end
        end
    end

    function showSingle(result)
        drawImage(singleAxes(2),result.processed);
        drawImage(singleAxes(3),mat2gray(result.score));
        if isfield(result,'scoreTitle')
            title(singleAxes(3),result.scoreTitle);
        else
            title(singleAxes(3),singleTitles(3));
        end
        drawImage(singleAxes(4),result.mask);
        drawOverlay(singleAxes(5),raw,result.mask);
        if ~isempty(gt)
            drawOverlay(singleAxes(6),raw,result.mask,gt);
        end
    end

    function resetZoom()
        if isempty(raw)
            return;
        end
        limits = { [0.5 size(raw,2)+0.5], [0.5 size(raw,1)+0.5] };
        set([singleAxes(1),compareAxes(1)],{'XLim','YLim'},repmat(limits,2,1));
    end

    function zoomBy(factor)
        % Halve or double the visible region around its center, keeping pixels square.
        if isempty(raw)
            return;
        end
        ax = singleAxes(1);
        if tabs.SelectedTab == compareTab
            ax = compareAxes(1);
        end
        full = [size(raw,2) size(raw,1)];
        span = [diff(ax.XLim) diff(ax.YLim)] * factor;
        span = min(max(span,full / 16),full);
        middle = [mean(ax.XLim) mean(ax.YLim)];
        low = min(max(middle - span / 2,0.5),full + 0.5 - span);
        limits = {[low(1) low(1)+span(1)], [low(2) low(2)+span(2)]};
        set([singleAxes(1),compareAxes(1)],{'XLim','YLim'},repmat(limits,2,1));
    end

    function updateFullButton()
        fullButton.Enable = ~isempty(results{methods == method.Value});
    end

    function openFullFigure()
        try
            result = results{methods == method.Value};
            if ~isempty(result)
                visualizeResults(raw,result,gt);
            end
        catch exception
            showError(exception.message);
        end
    end

    function setStatus(message)
        if ~isempty(info) && info.isReference
            message = string(message) + newline + referenceNote;
        end
        status.Text = char(message);
    end

    function showError(message)
        if isvalid(fig)
            setStatus(message);
            if strcmp(fig.Visible,'on')
                uialert(fig,char(message),'Fabric defect detection');
            end
        end
    end
end

function [tab,axesList,metrics] = imageTab(tabs,name,titles,columns,tableHeight)
tab = uitab(tabs,'Title',name);
count = numel(titles);
grid = uigridlayout(tab,[count+1 1],'RowHeight',[repmat({'1x'},1,count),{tableHeight}]);
grid.RowSpacing = 3;
axesList = gobjects(1,count);
for k = 1:count
    ax = uiaxes(grid,'XColor','none','YColor','none','YDir','reverse', ...
        'DataAspectRatio',[1 1 1],'XLim',[0 1],'YLim',[0 1], ...
        'TickLength',[0 0]);
    ax.Layout.Row = k;
    colormap(ax,gray(256));
    ax.CLim = [0 1];
    title(ax,titles(k));
    axtoolbar(ax,{'pan','zoomin','zoomout'});
    axesList(k) = ax;
end
linkaxes(axesList,'xy');
metrics = uitable(grid,'ColumnName',columns,'ColumnWidth','fit','RowName',{}, ...
    'Data',cell(0,numel(columns)));
metrics.Layout.Row = count+1;
end

function clearImages(axesList,titles)
for k = 1:numel(axesList)
    cla(axesList(k));
    title(axesList(k),titles(k));
end
end

function drawImage(ax,values)
image('Parent',ax,'CData',im2double(values),'CDataMapping','scaled');
end

function drawOverlay(ax,raw,pred,gt)
drawImage(ax,raw);
if nargin < 4
    red = pred;
    green = false(size(pred));
    blue = green;
else
    red = pred & ~gt;
    green = pred & gt;
    blue = ~pred & gt;
end
colors = cat(3,uint8(red),uint8(green),uint8(blue)) .* uint8(255);
image('Parent',ax,'CData',colors,'AlphaData',0.5 * double(red | green | blue));
end

function row = metricsRow(result,gt)
row = {result.stats.totalAreaPx,result.stats.areaPercent,result.stats.count,result.runtimeSec, ...
    'n/a','n/a','n/a','n/a'};
if ~isempty(gt)
    m = evaluateMetrics(result.mask,gt);
    values = [m.precision,m.recall,m.f1,m.iou];
    for k = find(~isnan(values))
        row{k+4} = values(k);
    end
end
end
