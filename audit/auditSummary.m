function auditSummary
% Selected columns from the 20261212_175657 development run.
old=readtable('audit/originalDev.csv','TextType','string');
T=readtable('audit/pilot.csv','TextType','string'); A=table;
for m=["baseline","gabor","glcm","improved"]
 R=readtable("audit/"+m+".csv",'TextType','string');
 D=old(old.method==m,:);assert(isequal(D.image_id,R.id)&&isequal(D.TP,R.tp)&&isequal(D.FP,R.fp)&&isequal(D.gtRegionsHit,R.hits)&&isequal(D.gtPx,R.gt))
 disp(m);disp(sum(R{:,12:22}));disp(sum(R{:,12:15}>0));disp([sum(R.hits),sum(R.mid>0),sum(R.gt>0&R.white==0),sum(R.alpha),sum(R.gt<20),sum(R.gt>0&R.tp+R.fp>0)])
 if m~="improved",R.lost(:)=0;end
 A=[A;metrics(R,m)];
end
for k=[2 3 4]
 for t=[.8 1 1.2]
 Q=T(T.k==k&T.t==t,:); A=[A;metrics(Q,k+"_"+t)];
 end
end
B=readtable('audit/pilotB.csv','TextType','string');
for t=[.8 .9 1 1.2]
 Q=B(B.t==t,:);A=[A;metrics(Q,"B_"+t)];
end
disp(A);writetable(A,'audit/summary.csv');
Q=T(T.k==2&T.t==1,:);
for len=[2 3]
 f=extractAfter(Q.id,9);if len==3,f=extractBetween(Q.id,6,8);end
 for i=unique(f)'
 x=f==i&Q.gt>0;n=f==i&Q.gt==0;
 disp([i,sum(x),sum(R.tp(x)>0),sum(Q.tp(x)>0),sum(Q.fp(n)>0),sum(Q.lost(x))])
 end
end
disp(Q(Q.lost>0|ismember(Q.id,["0002_002_00","0005_002_01","0016_006_02","0013_000_05","0002_000_02"]),:))
end
function a=metrics(R,name)
d=R.gt>0;t=sum(R.tp);f=sum(R.fp);g=sum(R.gt);err=abs(R.tp+R.fp-R.gt);
a=table(name,t,f,g,t/(t+f),t/g,2*t/(t+f+g),sum(R.tp>0),sum(R.fp(~d)>0),sum(R.leftfp),sum(R.lost),sum(R.tp./(R.gt+R.fp)>=.1),sum(R.tp./(R.gt+R.fp)>=.5),mean(err(d)),sum(err(d)<=.25*R.gt(d)), 'VariableNames',split("method tp fp gt precision recall F1 hit alarm leftfp lost iou10 iou50 MAE within25")');
end
