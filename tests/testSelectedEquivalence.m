function testSelectedEquivalence
% Compare evaluation masks with independent archived-kernel replay and saved CSVs.
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'app'),fullfile(root,'config'),fullfile(root,'src'));
base = fullfile(root,'results','metrics');
out = fullfile(base,'final_integration');
source = fullfile(root,'audit','fair16_codex');
catalog = guiImageCatalog();
rows = catalog(~catalog.isReference,:);
assert(height(rows)==91 && all(rows.split=="dev"))
cases = readtable(fullfile(source,'all_cases.csv'),'TextType','string');
scores = readtable(fullfile(source,'all_scores.csv'),'TextType','string');
target = readtable(fullfile(root,'audit','target16_codex','metrics42.csv'),'TextType','string');
target = target(target.method=="marginAB",:);
actual = readtable(fullfile(out,'per_image.csv'),'TextType','string');
summary = readtable(fullfile(out,'summary.csv'),'TextType','string');
assert(height(actual)==364)
thresholdFile = fullfile(out,'references_thresholds.csv');
options = detectImportOptions(thresholdFile,'Delimiter',',');
measured = readtable(thresholdFile,setvartype(options,{'method','fabric_type','version'},'string'));
assert(height(measured)==28)
cfg = defaultConfig();
checks = cell(364,8);
index = 0;
for method = ["baseline","gabor","glcm","improved"]
    version = cfg.selected.(method);
    refs = guiReferences(true,[],method);
    refs = refs.(method);
    for j = 1:height(rows)
        id = rows.image_id(j);
        expected = cases(cases.id==id & cases.method==version,:);
        result = actual(actual.image_id==id & actual.method==method,:);
        assert(height(expected)==1 && height(result)==1)
        file = method+"_"+id+".mat";
        archived = load(fullfile(base,'r07_archive',file));
        integrated = load(fullfile(out,file));
        ref = refs([refs.fabricType]==rows.fabric_type(j));
        calibration = measured(measured.version==version & measured.fabric_type==ref.fabricType,:);
        assert(height(calibration)==1)
        compareNumbers(calibration.threshold,double(archived.threshold))
        assert(isequal(archived.roi,integrated.roi) && isequal(archived.mask,integrated.pred), ...
            'Different ROI or mask: %s',file)
        assert(islogical(integrated.pred) && ~any(integrated.pred(~integrated.roi)))
        gt = false(size(archived.mask));
        if rows.is_defective(j), gt = imread(fullfile(root,rows.mask_path(j)))>0; end
        m = evaluateMetrics(archived.mask,gt);
        assert(isequal([expected.gt expected.tp expected.fp expected.n], ...
            [nnz(gt) m.TP m.FP nnz(archived.mask)]))
        assert(isequal([result.gtPx result.TP result.FP result.FN result.TN result.predictedPx result.componentCount], ...
            [nnz(gt) m.TP m.FP m.FN m.TN nnz(archived.mask) bwconncomp(archived.mask,8).NumObjects]))
        assert(logical(result.imageDetected)==any(archived.mask(:)) && logical(result.overlapsGT)==(m.TP>0))
        compareNumbers([m.precision m.recall m.f1 m.iou], ...
            [result.precision result.recall result.f1 result.iou])
        compareNumbers(double(ref.threshold),double(archived.threshold))
        guiFile = fullfile(base,'r07_gui',file);
        if isfile(guiFile)
            gui = load(guiFile);
            assert(isequal(gui.mask,integrated.pred))
        end
        index = index+1;
        checks(index,:) = {id,method,version,double(ref.threshold),double(archived.threshold), ...
            nnz(archived.mask~=integrated.pred),nnz(archived.roi~=integrated.roi),isfile(guiFile)};
    end
    group = summary(summary.method==method & summary.plannedImageCount==91,:);
    expected = scores(scores.method==version,:);
    compareNumbers([group.imageAccuracy group.balancedAccuracy group.imageRecall group.imageFP ...
        group.gtHitCount group.microF1 group.macroF1 group.iouAtLeast010 group.iouAtLeast050 ...
        group.areaMAEPx group.areaMAPE group.areaWithin25Count group.jointCount], ...
        [expected.accuracy expected.balanced expected.recall expected.fa expected.hit expected.micro ...
        expected.macro expected.i10 expected.i50 expected.mae expected.mape expected.area25 expected.joint])
    if method=="improved"
        assert(isequal([group.TP group.FP group.FN],[target.tp target.fp 35266]))
        assert(isequal([group.imageTP group.imageFP group.imageFN group.imageTN],[54 2 9 26]))
    end
    disp("PASS "+version)
end
evidence = cell2table(checks,'VariableNames',{'image_id','method','version','threshold', ...
    'archiveThreshold','differentMaskPixels','differentROIPixels','guiCompared'});
writetable(evidence,fullfile(out,'equivalence.csv'));
assert(nnz(evidence.guiCompared)==28)
fprintf('Compared %d GUI cases.\n',nnz(evidence.guiCompared))
end

function compareNumbers(a,b)
% CSV decimal round trips only. Mask and ROI comparisons have zero tolerance.
assert(all((isnan(a)&isnan(b)) | abs(a-b)<=1e-12*max(1,abs(b))))
end
