function b3_channels
% Single-channel screening on the DESIGN half only. 3-fold normals.
[~,~,d]=auditSetup(42);k=folds3(d);h=halves(d);N=~d.is_defective;T=table;
tp=[1.5 1.5;2.5 2.5;4 4;12 1.5;1.5 12;30 2;2 30];nt=size(tp,1);
sc=[1.5 6;2 8;3 12;4 16];
for fab=unique(d.fabric_type)',for f=1:3
 R=pwFit(d(N&d.fabric_type==fab&k~=f,:));
 for i=find(d.fabric_type==fab&(N&k==f|h==1&f==1))'
  raw=imread(d.image_path(i));g=readGT(d(i,:),size(raw));[J,x]=pwFlat(raw);g=g(:,x);
  Z=pwScore(J,R,tp);
  for q=1:size(sc,1),D=imgaussfilt(J,sc(q,1),'Padding','symmetric')-imgaussfilt(J,sc(q,2),'Padding','symmetric');u=D(1:4:end,1:4:end);Z(:,:,nt+q)=(D-median(u(:)))/(1.4826*median(abs(u(:)-median(u(:)))));end
  for q=1:size(Z,3),D=Z(:,:,q);T=[T;table(d.image_id(i),fab,N(i),nnz(g),q,max(D(:)),max(-D(:)),mxx(D,g),mxx(-D,g),std(D(:)),'VariableNames',{'id','fabric','normal','gt','ch','pos','neg','posG','negG','sd'})];end
 end
end,end
writetable(T,'audit/indep16/b3_channels.csv')
nm=["pw1.5","pw2.5","pw4","pwV12","pwH12","pwV30","pwH30","dog1.5","dog2","dog3","dog4"];
for q=1:max(T.ch),t=T(T.ch==q,:);a=max(t.pos,t.neg);G=max(t.posG,t.negG);c=zeros(height(t),1);
 for fab=unique(t.fabric)',m=t.fabric==fab;c(m)=median(a(m&t.normal));end
 A=a./c;Gr=G./c;n=A(t.normal);df=~t.normal;fprintf('%-8s argmaxGT %d/%d  hit@FA(0,2,4,8 of 84): ',nm(q),nnz(G(df)==a(df)),nnz(df));
 s=sort(n,'descend');for u=[1 3 5 9],fprintf('%d ',nnz(Gr(df)>s(u)));end
 fprintf(' normal ratio q50..max %s sd %.2f\n',mat2str(round(quantile(n,[.5 .9 .97 1]),2)),mean(t.sd(t.normal)));
end
end
function y=mxx(D,g),y=max([-inf;double(D(g))]);end
