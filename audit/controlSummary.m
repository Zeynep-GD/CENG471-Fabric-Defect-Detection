function controlSummary
T=readtable('audit/control.csv','TextType','string');T=sortrows(T,'id');
R=readtable('audit/improved.csv','TextType','string');assert(isequal(T.id,R.id))
Q=readtable('audit/pilot.csv','TextType','string');Q=Q(Q.k==2&Q.t==1,:);
S=table;
for A={R,T,Q}
 D=A{1}; iou=D.tp./(D.gt+D.fp);d=D.gt>0;
 disp([sum(D.tp>0) sum(D.fp>0&~d) sum(iou>=.1) sum(iou>=.5) sum(D.tp) sum(D.fp) mean(abs(D.gt(d)-D.tp(d)-D.fp(d))) 2*sum(D.tp)/sum(D.tp+D.fp+D.gt)])
end
for k=1:2
 label=extractBetween(T.id,6,8);if k==2,label=extractAfter(T.id,9);end
 for key=unique(label)'
 x=label==key&Q.gt>0;n=label==key&Q.gt==0;
 S=[S;table(key,sum(x),sum(R.tp(x)>0),sum(T.tp(x)>0),sum(Q.tp(x)>0),sum(n),sum(R.fp(n)>0),sum(T.fp(n)>0),sum(Q.fp(n)>0),sum(Q.lost(x)),'VariableNames',split("key N improved control pilot normals faI faC faP lostA")')];
 end
end
writetable(S,'audit/groups.csv')
disp(sum(T.tp)/sum(T.gt+T.fp));disp(2*sum(T.tp)/sum(T.gt+T.tp+T.fp))
disp([sum(R.gt>0&R.gt<20),sum(Q.hits),sum(R.lost>0),sum(Q.lost==Q.gt&Q.gt>0)])
end
