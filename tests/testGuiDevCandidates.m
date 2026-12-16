function testGuiDevCandidates
% Check the actual GUI entry point against the archived seed-42 dev results.
root = fileparts(fileparts(mfilename('fullpath')));
oldPath = path;
cleanupPath = onCleanup(@() path(oldPath));
addpath(fullfile(root,'app'));
folder = fullfile(root,'results','metrics','marginAB');
if ~isfolder(folder), mkdir(folder); end
archived = readtable(fullfile(root,'audit','fair16_codex','improved_cases.csv'),'TextType','string');
archived = archived(archived.method=="improved_marginAB",:);
app = fabricDefectApp('Visible','off');
closeApp = onCleanup(@() delete(app.figure));
catalog = guiImageCatalog();
evaluation = catalog(~catalog.isReference,:);
assert(height(evaluation)==91 && all(evaluation.split=="dev"))
app.method.Value = 'Improved';
review = cell(height(evaluation),8);
n = 0;
for i = 1:height(evaluation)
    item = evaluation(i,:);
    selected = app.selectImage(item.image_id);
    assert(~isempty(selected) && selected.imageId == item.image_id)
        saved = archived(archived.id == item.image_id,:);
        result = app.runSelected();
        method = "Improved";
        assert(height(saved)==1 && ~isempty(result),'%s / %s: %s',item.image_id,method,app.status.Text)
        truth = false(size(result.mask));
        if item.is_defective
            truth = imread(fullfile(root,item.mask_path)) > 0;
        end
        tp = nnz(result.mask & truth);
        fp = nnz(result.mask & ~truth);
        assert(isequal([tp,fp,nnz(truth)],[saved.tp,saved.fp,saved.gt]), ...
            'GUI changed the development counts for %s / %s.',item.image_id,method)
        assert(result.stats.totalAreaPx == tp + fp && isequal(size(result.mask),size(truth)))
        n = n+1;
        review(n,:) = {item.image_id,method,nnz(truth),tp,fp,tp/(nnz(truth)+fp), ...
            logical(item.is_defective) && tp == 0,~item.is_defective && fp > 0};
end
allRows = cell2table(review,'VariableNames',{'image_id','method','gt_px','tp','fp','iou','miss','false_alarm'});
writetable(allRows,fullfile(folder,'gui_final_evaluation.csv'));
writetable(allRows(allRows.miss | allRows.false_alarm,:),fullfile(folder,'gui_final_review_cases.csv'));

app.selectImage("0102_010_03");
app.roi.Value = true;
app.method.Value = 'Improved';
single = app.runSelected();
assert(~isempty(single) && nnz(single.mask)==25827+3823)
assert(strcmp(app.roi.Enable,'off') && app.roi.Value);
mixed = app.compareAll();
assert(numel(mixed)==4 && all(~cellfun(@isempty,mixed)),app.status.Text)
assert(isequal(mixed{4}.mask,single.mask))
fprintf('PASS: 91 Improved GUI predictions matched marginAB. Run and Compare all passed.\n')
end
