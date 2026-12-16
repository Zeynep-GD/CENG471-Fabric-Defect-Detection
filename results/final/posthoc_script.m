% Post-evaluation analysis of the saved official results. No detector is run.
root = 'C:/School_Project/Image'; cd(root);
addpath(fullfile(root,'src'),fullfile(root,'experiments'),fullfile(root,'config'),genpath(fullfile(root,'experiments')));
d = dir(fullfile(root,'results','final','test_2*')); assert(numel(d)==1);
out = fullfile(d.folder,d.name);
opts = detectImportOptions(fullfile(out,'per_image.csv'),'Delimiter',',');
opts = setvartype(opts,{'image_id','fabric_type','method','note'},'string');
T = readtable(fullfile(out,'per_image.csv'),opts);
assert(height(T)==388 && numel(unique(T.image_id))==97);
T.def = logical(T.is_defective); T.hit = logical(T.overlapsGT); T.alarm = logical(T.imageDetected);
T.err = T.predictedPx - T.gtPx;
T.code = extractBetween(T.image_id,6,8);
T.size = strings(height(T),1);
T.size(T.def & T.gtPx<1000) = "1_small_lt1000";
T.size(T.def & T.gtPx>=1000 & T.gtPx<5000) = "2_medium_1000_4999";
T.size(T.def & T.gtPx>=5000) = "3_large_ge5000";
g = @(m) T(T.method==m,:);
methods = ["baseline","gabor","glcm","improved"];
for m = methods
    r = g(m); D = r(r.def,:); N = r(~r.def,:);
    fprintf(['%s | meanAbs %.1f medAbs %.1f signedMean %.1f signedMed %.1f MAPE %.1f%% medAPE %.1f%% w25 %d joint %d | ' ...
        'normPredTotal %d normPredMeanAll %.1f | runMean %.4f runMed %.4f | gtRegions %d hit %d | missedImg %d silent %d wrongPlace %d\n'], m, ...
        mean(abs(D.err)),median(abs(D.err)),mean(D.err),median(D.err),100*mean(abs(D.err)./D.gtPx),100*median(abs(D.err)./D.gtPx), ...
        nnz(abs(D.err)<=.25*D.gtPx),nnz(abs(D.err)<=.25*D.gtPx & D.iou>=.5), ...
        sum(N.predictedPx),mean(N.predictedPx),mean(r.runtimeSec),median(r.runtimeSec), ...
        sum(D.gtRegions),sum(D.gtRegionsHit),nnz(~D.hit),nnz(~D.alarm),nnz(D.alarm & ~D.hit));
end
for key = ["code","size"]
    S = table();
    for m = methods
        r = g(m); r = r(r.def,:);
        for v = unique(r.(key))'
            x = r(r.(key)==v,:);
            S = [S; table(m,v,height(x),nnz(x.alarm),nnz(x.hit),nnz(x.iou>=.1),nnz(x.iou>=.5), ...
                2*sum(x.TP)/(2*sum(x.TP)+sum(x.FP)+sum(x.FN)),mean(x.f1),mean(abs(x.err)), ...
                'VariableNames',{'method','group','n','alarm','hit','iou10','iou50','microF1','macroF1','areaMAE'})]; %#ok<AGROW>
        end
    end
    writetable(S,fullfile(out,"posthoc_by_"+key+".csv")); disp(S)
end
% ROI safety: same Step4+edge14 ROI as the comparison methods; annotations only, no detector.
man = readtable(fullfile(root,'dataset','manifest.csv'),'Delimiter',',','TextType','string');
man = man(man.split=="test" & man.is_defective==1,:);
partial=0; full=0; comps=0; lost=0; gtTotal=0; px=0;
for k = 1:height(man)
    raw = imread(fullfile(root,man.image_path(k))); gt = imread(fullfile(root,man.mask_path(k)))>0;
    [~,~,roi] = features14(raw);
    ex = nnz(gt & ~roi); px = px+ex; gtTotal = gtTotal+nnz(gt);
    if ex==nnz(gt), full=full+1; elseif ex>0, partial=partial+1; fprintf('partial %s %d/%d\n',man.image_id(k),ex,nnz(gt)); end
    cc = bwconncomp(gt,8); comps = comps+cc.NumObjects;
    lost = lost+nnz(cellfun(@(p) ~any(roi(p)),cc.PixelIdxList));
end
fprintf('ROI excluded %d of %d (retained %.3f%%) partialImg %d fullImg %d lostComponents %d of %d\n',px,gtTotal,100*(1-px/gtTotal),partial,full,lost,comps);
I = g("improved");
disp(sortrows(I(I.def,{'image_id','gtPx','predictedPx','TP','f1','iou','imageDetected','overlapsGT'}),'iou','descend'));
disp(I(~I.def & I.alarm,{'image_id','predictedPx'}));
x = g("baseline"); fprintf('0080 gtPx %d\n',x.gtPx(x.image_id=="0080_036_01"));
disp(T(T.image_id=="0080_036_01",{'method','gtPx','predictedPx','TP','roiExcludedGtPx'}));
