function b4_signs
o=detectImportOptions('audit/indep16/b3_channels.csv');o=setvartype(o,{'id','fabric'},'string');T=readtable('audit/indep16/b3_channels.csv',o);T.normal=logical(T.normal);
nm=["pw1.5","pw2.5","pw4","pwV12","pwH12","pwV30","pwH30","dog1.5","dog2","dog3","dog4"];
for q=1:11,t=T(T.ch==q,:);c=ones(height(t),2);for fab=unique(t.fabric)',m=t.fabric==fab;c(m,:)=repmat([median(t.pos(m&t.normal)) median(t.neg(m&t.normal))],nnz(m),1);end
 P=[t.pos t.neg]./c;G=[t.posG t.negG]./c;n=P(t.normal,:);d=~t.normal;
 fprintf('%-7s',nm(q));for s=1:2,z=sort(n(:,s),'descend');fprintf(' sign%d hit@FA0,2,4,8:',s);for u=[1 3 5 9],fprintf('%d ',nnz(G(d,s)>z(u)));end,fprintf('[max %.2f %.2f %.2f %.2f]',z([1 2 3 5]));end
 % joint: both signs share the same ratio, require FA<=2,4 in union
 r=max(n,[],2);z=sort(r,'descend');fprintf(' joint:');for u=[1 3 5 9],fprintf('%d ',nnz(any(G(d,:)>z(u),2)));end
 ids=t.id(t.normal);[~,o]=sort(r,'descend');fprintf(' top normals %s\n',strjoin(ids(o(1:5)),' '));
end
end
