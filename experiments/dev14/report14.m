function report14
out="results/metrics/dev14/";
A=[readtable(out+"comparison.csv","TextType","string");readtable(out+"balanced.csv","TextType","string")];
G=table;
for m=unique(A.m)'
 t=A(A.m==m,:);assert(height(t)==5)
 vals=[mean(t.hit) mean(t.i10) mean(t.i50) mean(t.alarm) min(t.alarm) max(t.alarm) mean(t.F1) std(t.F1) mean(t.mIoU) mean(t.MAE) mean(t.within25) mean(t.tiny)];
 G=[G;[table(m) array2table(vals,'VariableNames',split("hit i10 i50 alarm lo hi F1 sd mIoU MAE within25 tiny")')]];
end
writetable(G,out+"mean.csv");disp(G)
T=readtable(out+"direct.csv",'TextType','string');
F=table;
for m=unique(T.method)'
 t=T(T.method==m,:);d=t.gt>0;
 for code=["all" "no010" "no0102" unique(extractBetween(t.id(d),6,8))']
  x=extractBetween(t.id,6,8)==code;
  if code=="all",x=true(size(d));elseif code=="no010",x=~contains(t.id,"_010_");elseif code=="no0102",x=~startsWith(t.id,"0102_");end
  g=t.gt(x);p=t.tp(x);f=t.fp(x);u=p./(g+f);
  vals=[sum(g>0) sum(p>0) sum(u>=.1) sum(u>=.5) sum(p) sum(f) 2*sum(p)/sum(p+g+f) mean(u(g>0))];
  F=[F;[table(m,code) array2table(vals,'VariableNames',split("N hit i10 i50 TP FP F1 mIoU")')]];
 end
end
writetable(F,out+"codes.csv")
r=sortrows(T(T.method=="RMS",:),'id');s=sortrows(T(T.method=="dualStrict",:),'id');
assert(isequal(r.id,s.id))
for u=[0 .1 .5]
 x=r.tp./(r.gt+r.fp);y=s.tp./(s.gt+s.fp);
 if u==0,x=x>0;y=y>0;else,x=x>=u;y=y>=u;end
 fprintf('IoU %.2f gained %d lost %d\n',u,nnz(y&~x),nnz(x&~y))
end
end
