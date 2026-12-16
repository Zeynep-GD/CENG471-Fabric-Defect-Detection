function c_frozenhalves
[~,~,d]=auditSetup(42);h=halves(d);o=detectImportOptions('audit/indep16/a7_cv.csv');o=setvartype(o,{'id','fabric','method'},'string');T=readtable('audit/indep16/a7_cv.csv',o);T.def=logical(T.def);
[~,j]=ismember(T.id,d.image_id);T.h=h(j);
for q=1:2,s=summ(T(T.h==q|~T.def,:));fprintf('half %d (x3 folds)\n',q);disp(s(:,{'m','nDef','imgTP','imgFP','touch','wrongPlace','iou10','iou30','iou50','fpReg','miF1','maIoU','a25'}));end
end
