function c1_simple
% Signed DoG detector. Choices are made on the design half; check half is printed separately.
[~,~,d,C]=auditSetup(42);k=folds3(d);h=halves(d);N=find(~d.is_defective);D=find(d.is_defective);
P=nan(height(d),3,2);
for i=1:height(d),z=load(fullfile(C,d.image_id(i)+"_sdog.mat"));S(i)=z;for q=1:3,a=z.M(:,:,q);P(i,q,1)=max(a(:));P(i,q,2)=max(-a(:));end,end
save(fullfile(C,'sdogpeaks.mat'),'P');
cf={2,3,[1 3],[2 3],[1 2 3]};nm=["d3","d4","d2+d4","d3+d4","d2+d3+d4"];T=table;
for a=1:numel(cf)
 for kap=1.1:.1:1.6,for fr=[.35 .5],for lo=[.5 .7]
  tag=nm(a)+sprintf('|k%.1f|f%.2f|l%.1f',kap,fr,lo);R=table;
  for f=1:3,for i=[N(k(N)==f);D(h(D)==1)]'
    q=N(k(N)~=f&d.fabric_type(N)==d.fabric_type(i));c=squeeze(median(P(q,:,:),1));
    m=sdogMask(S(i).M,S(i).x,size(S(i).g),c,cf{a},kap,fr,lo);R=[R;mrow(d.image_id(i),d.fabric_type(i),d.is_defective(i),tag,m,S(i).g)];
  end,end
  s=summ(R);T=[T;s(:,{'m','nDef','imgTP','imgFP','touch','wrongPlace','iou10','iou30','iou50','fpReg','miF1','maIoU','a25','over','under'})];
 end,end,end
end
writetable(T,'audit/indep16/c1_design.csv');disp(T(T.imgFP<=8,:))
end
