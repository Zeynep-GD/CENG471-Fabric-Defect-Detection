function A=summ14(T)
A=table;
for m=unique(T.method,'stable')'
 q=T(T.method==m,:);d=q.gt>0;u=q.tp./(q.gt+q.fp);err=abs(q.tp+q.fp-q.gt);
 v=[sum(q.tp>0) sum(u>=.1) sum(u>=.5) sum(q.fp(~d)>0) 2*sum(q.tp)/sum(q.gt+q.tp+q.fp) mean(u(d)) mean(err(d)) median(err(d)) sum(d&err<=.25*q.gt) sum(q.match) sum(q.extra) sum(q.left) sum(q.band) sum(q.lost) sum(q.erased) sum(q.gt<20&q.tp>0) sum(q.tp) sum(q.fp)];
 A=[A;[table(m),array2table(v,'VariableNames',split("hit i10 i50 alarm F1 mIoU MAE med within25 match extra left band lost erased tiny TP FP")')]];
end
disp(A)
end
