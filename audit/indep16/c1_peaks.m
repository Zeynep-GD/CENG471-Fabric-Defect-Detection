function c1_peaks
% Stage A: which scale set, judged on peaks only. Design half decides; check half is NOT printed here.
[~,~,d,C]=auditSetup(42);k=folds3(d);h=halves(d);N=find(~d.is_defective);D=find(d.is_defective);
P=nan(height(d),3,2);G=P;
for i=1:height(d),z=load(fullfile(C,d.image_id(i)+"_sdog.mat"));g=z.g(:,z.x);
 for q=1:3,for s=1:2,a=(3-2*s)*z.M(:,:,q);P(i,q,s)=max(a(:));G(i,q,s)=max([-inf;a(g)]);end,end
end
save(fullfile(C,'sdogpeaks.mat'),'P','G');
cf={1,2,3,[1 3],[2 3],[1 2 3]};nm=["d2","d3","d4","d2+d4","d3+d4","d2+d3+d4"];
for a=1:numel(cf)
 fprintf('%-9s',nm(a));
 for kap=1:.05:1.6,fa=0;al=0;hit=0;
  for f=1:3,for fab=unique(d.fabric_type)'
   q=N(k(N)~=f&d.fabric_type(N)==fab);c=median(P(q,cf{a},:),1);
   e=N(k(N)==f&d.fabric_type(N)==fab);x=D(h(D)==1&d.fabric_type(D)==fab);
   fa=fa+nnz(any(P(e,cf{a},:)./c>kap,[2 3]));al=al+nnz(any(P(x,cf{a},:)./c>kap,[2 3]));hit=hit+nnz(any(G(x,cf{a},:)./c>kap,[2 3]));
  end,end
  fprintf(' k%.2f:%d/%d/%d',kap,fa,al,hit);
 end
 fprintf('   (FA of 84 / alarms of 96 / peak-on-GT of 96)\n');
end
end
