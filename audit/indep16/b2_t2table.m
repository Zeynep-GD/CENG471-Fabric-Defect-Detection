function b2_t2table
o=detectImportOptions('audit/indep16/b1_t2.csv');o=setvartype(o,{'id','fabric'},'string');T=readtable('audit/indep16/b1_t2.csv',o);T.def=logical(T.def);
for f=1:3,t=T(T.fold==f,:);P=t{:,6:10};G=t{:,11:15};
 fprintf('fold %d argmax-in-GT per support %s any %d\n',f,mat2str(sum(P(t.def,:)==G(t.def,:))),nnz(any(P(t.def,:)==G(t.def,:),2)));
 for q=[1.1 1.2 1.3 1.4 1.5 1.7],fprintf(' k=%.1f FA %d/28 alarm %d hit %d | per support FA %s hit %s\n',q,nnz(any(P(~t.def,:)>q,2)),nnz(any(P(t.def,:)>q,2)),nnz(any(G(t.def,:)>q,2)),mat2str(sum(P(~t.def,:)>q)),mat2str(sum(G(t.def,:)>q)));end
end
n=T(~T.def,:);x=n{:,6:10};disp('normal peak/center quantiles .5 .8 .9 .95 1');disp(quantile(x,[.5 .8 .9 .95 1]))
t=T(T.def&T.fold==1,:);disp(t(max(t{:,11:15},[],2)<1.4,[2 5 6:15]))
end
