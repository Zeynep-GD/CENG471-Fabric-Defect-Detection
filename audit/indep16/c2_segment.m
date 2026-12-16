function c2_segment
% Stage B. Fixed from stage A (design half): scales 3/12 + 4/16, kappa 1.30 (FA<=7/84 like frozen), and 1.20 as second point.
% Segmentation constants picked on the design half at kappa 1.30, then everything is printed once for the check half.
[~,~,d,C]=auditSetup(42);k=folds3(d);h=halves(d);N=find(~d.is_defective);D=find(d.is_defective);load(fullfile(C,'sdogpeaks.mat'),'P');
for i=1:height(d),S(i)=load(fullfile(C,d.image_id(i)+"_sdog.mat"));end
F=[.35 .5;.5 .5;.35 .7;.5 .7;.65 .5;.65 .7];T=table;
for a=1:size(F,1),T=[T;run(D(h(D)==1),1.3,F(a,1),F(a,2),sprintf('design f%.2f l%.2f',F(a,:)),[])];end
s=summ(T);pr(s);[~,b]=max(s.maIoU);fprintf('picked by design macro IoU: f%.2f l%.2f\n',F(b,:));
load(fullfile(C,'cv1.mat'),'refs');
for i=1:height(d),[~,p]=detect14(imread(d.image_path(i)),refs.("f_"+d.fabric_type(i)));rib{i}=p.ribbon;end
fprintf('ribbon fires on normals: %d/84\n',nnz(cellfun(@(x)any(x(:)),rib(N))));
U=table;
for kap=[1.2 1.3 1.4],for r=0:1
 if r,R=rib;else,R=[];end
 for q=1:2,x=run(D(h(D)==q),kap,F(b,1),F(b,2),sprintf('k%.1f rib%d half%d',kap,r,q),R);U=[U;x];end
end,end
writetable(U,'audit/indep16/c2_sdog.csv');s=summ(U);pr(s);writetable(s,'audit/indep16/c2_summary.csv');
U.method=extractBefore(U.method,' half');[~,j]=unique(U(:,{'id','method','fold'}),'stable');U=U(j,:);s=summ(U);pr(s);writetable(s,'audit/indep16/c2_summary_all.csv');
 function R=run(X,kap,fr,lo,tag,rb)
  R=table;
  for f=1:3,for i=[N(k(N)==f);X]'
   q=N(k(N)~=f&d.fabric_type(N)==d.fabric_type(i));c=reshape(median(P(q,:,:),1),3,2);
   m=sdogMask(S(i).M,S(i).x,size(S(i).g),c,[2 3],kap,fr,lo);if ~isempty(rb),m=m|rb{i};end
   t=mrow(d.image_id(i),d.fabric_type(i),d.is_defective(i),tag,m,S(i).g);t.fold=f;R=[R;t];
  end,end
 end
end
function pr(s),disp(s(:,{'m','nDef','imgTP','imgFP','touch','wrongPlace','iou10','iou30','iou50','fpReg','miF1','maIoU','medIoU','a25','a50','MAE'}));end
