function A=archive14
out="results/metrics/dev14/";A=table;
for method=["improved","control","pilot"]
 q=readtable("audit/"+method+".csv",'TextType','string');
 if method=="pilot",q=q(q.k==2&q.t==1,:);end
 assert(height(q)==91 && sum(q.gt)==83711)
 d=q.gt>0;u=q.tp./(q.gt+q.fp);err=abs(q.tp+q.fp-q.gt);
 v=[sum(q.tp>0) sum(u>=.1) sum(u>=.5) sum(q.fp(~d)>0) 2*sum(q.tp)/sum(q.gt+q.tp+q.fp) mean(u(d)) mean(err(d)) median(err(d)) sum(d&err<=.25*q.gt) sum(q.gt<20&q.tp>0)];
 A=[A;[table(method),array2table(v,'VariableNames',split("hit i10 i50 alarm F1 mIoU MAE med within25 tiny")')]];
end
writetable(A,out+"archive.csv");disp(A)
end
