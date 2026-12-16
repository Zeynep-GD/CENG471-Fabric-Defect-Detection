function a11_opcurve
% Is the calibMedian gain real, or just a lower threshold? Sweep one factor on both statistics.
% detect14 is called once per image/fold; only its last steps (local14 + strict rule) are replayed.
[~,~,d,C]=auditSetup(42);k=folds3(d);h=halves(d);N=find(~d.is_defective);D=find(d.is_defective);
o=detectImportOptions('audit/indep16/a7_widemax.csv');o=setvartype(o,{'image_id','fabric_type'},'string');W=readtable('audit/indep16/a7_widemax.csv',o);assert(isequal(W.image_id,d.image_id))
V=[ones(5,1) [.7 .8 .9 1 1.1]';2*ones(6,1) [1 1.15 1.25 1.35 1.5 1.7]';3*ones(1,1) 1];nm=["max","medInterior","off"];T=table;bad=0;
for f=1:3,load(fullfile(C,"cv"+f+".mat"),'refs');
 for i=[N(k(N)==f);D]'
  raw=imread(d.image_path(i));g=readGT(d(i,:),size(raw));R=refs.("f_"+d.fabric_type(i));[m0,p]=detect14(raw,R);w=p.wideScore*R.widePeak;
  q=N(k(N)~=f&d.fabric_type(N)==d.fabric_type(i));
  for a=1:size(V,1)
   if V(a,1)==1,pk=V(a,2)*max(W.full(q));elseif V(a,1)==2,pk=V(a,2)*median(W.inX(q));else,pk=1e6;end
   v=w/pk;[~,j]=local14(p.hybridScore,p.step4,v,p.roi);s=imreconstruct(j&((v>=1.1)|(v>=.9&p.hybridScore>=1.6)),j);m=s|bwareaopen(j,50)|p.ribbon;
   if V(a,1)==1&&V(a,2)==1,bad=bad+~isequal(m,m0);end
   t=mrow(d.image_id(i),d.fabric_type(i),d.is_defective(i),nm(V(a,1))+sprintf('x%.2f',V(a,2)),m,g);t.fold=f;t.h=h(i);T=[T;t];
  end
 end
end
fprintf('replay mismatches at factor 1: %d\n',bad);writetable(T,'audit/indep16/a11_opcurve.csv');
c={'m','nDef','imgTP','imgFP','touch','wrongPlace','iou10','iou30','iou50','fpReg','miF1','maIoU','medIoU','a25','a50'};
s=summ(T);disp(s(:,c));writetable(s,'audit/indep16/a11_summary.csv');for q=1:2,s=summ(T(T.h==q|~T.def,:));disp("half "+q);disp(s(:,c));end
% who raises the normal alarms
x=T(~T.def&T.pred>0&ismember(T.method,["maxx1.00","medInteriorx1.15","medInteriorx1.35"]),:);disp(x(:,{'id','fabric','method','pred','fold'}))
end
