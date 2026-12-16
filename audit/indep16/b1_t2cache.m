function b1_t2cache
% 3-fold scores of the T2 idea. Stores peak statistics and normalised maps; no GT used in scoring.
[~,~,d,C]=auditSetup(42);k=folds3(d);N=~d.is_defective;S=t2Supports;T=table;
for f=1:3,for fab=unique(d.fabric_type)'
 R=t2Fit(d(N&d.fabric_type==fab&k~=f,:));RR.("f_"+fab)=R;
 for i=find(d.fabric_type==fab&(k==f|~N))'
  r=d(i,:);raw=imread(r.image_path);g=readGT(r,size(raw));[F,x]=t2Features(raw,R.freq);gg=g(:,x);M=zeros([size(raw) size(S,1)],'single');
  for s=1:size(S,1),D=t2Dist(t2Pool(F,S(s,:)),R.iC{s})/R.center(s);M(:,x,s)=D;a=gg;pk(s)=max(D(:));pg(s)=max([0;double(D(a))]);end
  T=[T;[table(f,r.image_id,r.fabric_type,logical(r.is_defective),nnz(g),'VariableNames',{'fold','id','fabric','def','gt'}) array2table([pk pg])]];
  if f==1||~r.is_defective,save(fullfile(C,"t2_"+r.image_id+"_"+f+".mat"),'M','-v6');end
 end
end,save(fullfile(C,"t2ref"+f+".mat"),'RR');end
writetable(T,'audit/indep16/b1_t2.csv')
for f=1:3,t=T(T.fold==f,:);P=t{:,6:10};G=t{:,11:15};
 fprintf('fold %d  argmax-in-GT per support: %s | any %d\n',f,mat2str(sum(P(t.def,:)==G(t.def,:))),nnz(any(P(t.def,:)==G(t.def,:),2)));
 for q=[1.1 1.2 1.3 1.4 1.5],fprintf(' k=%.1f FA %d/28 alarm %d hit %d |per support FA %s hit %s\n',q,nnz(any(P(~t.def,:)>q,2)),nnz(any(P(t.def,:)>q,2)),nnz(any(G(t.def,:)>q,2)),mat2str(sum(P(~t.def,:)>q)),mat2str(sum(G(t.def,:)>q)));end
end
end
