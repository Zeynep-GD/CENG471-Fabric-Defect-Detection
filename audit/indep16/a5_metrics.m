function a5_metrics
auditSetup;o=detectImportOptions('audit/indep16/a1_permethod.csv');o=setvartype(o,{'id','fabric','method'},'string');T=readtable('audit/indep16/a1_permethod.csv',o);T.def=logical(T.def);
S=summ(T);disp(S.m');show(S);writetable(S,'audit/indep16/a5_summary.csv')
D=T(T.method=="improved",:);D.code=extractBetween(D.id,6,8);
% archived record vs fresh run
A=readtable('audit/dualstrict_seed42.csv','TextType','string');disp(A.Properties.VariableNames);disp(head(A,2))
G=readtable('audit/dev14/gui_final_evaluation.csv','TextType','string');[~,i]=ismember(D.id,G{:,1});fprintf('archive equal tp/fp: %d\n',isequal(G.tp(i),D.tp)&&isequal(G.fp(i),D.fp));
disp('--- by fabric');s=summ(D,"fabric");disp(s(:,{'m','nDef','imgTP','imgFP','touch','iou10','iou30','iou50','miF1','maF1','maIoU','medRel','a25'}))
disp('--- by code');d=D(D.def,:);s=summ(d,"code");disp(s(:,{'m','nDef','imgTP','touch','iou10','iou30','iou50','miF1','maF1','maIoU','medRel','a25'}))
d.size=discretize(d.gt,[0 20 50 300 2000 inf],'categorical',{'<20','20-49','50-299','300-1999','>=2000'});d.size=string(d.size);
s=summ(d,"size");disp(s(:,{'m','nDef','imgTP','touch','iou10','iou30','iou50','miF1','maF1','maIoU','medRel','a25'}))
big=D.code=="010";u=D(~big,:);u.method(:)="no010";w=D(~(D.gt>=2000),:);w.method(:)="gt<2000";x=D(~(D.gt>=300),:);x.method(:)="gt<300";
S=summ([D(:,1:end-1);u(:,1:end-1);w(:,1:end-1);x(:,1:end-1)]);disp(S.m');show(S)
[~,i]=sort(d.gt,'descend');disp(d(i(1:8),{'id','gt','pred','tp','fp'}));fprintf('top5 share of GT %.3f, of TP %.3f\n',sum(d.gt(i(1:5)))/sum(d.gt),sum(d.tp(i(1:5)))/sum(d.tp));
end
