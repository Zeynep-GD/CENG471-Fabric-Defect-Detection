function compare14
out="results/metrics/dev14/";A=table;G=table;
for seed=[42 7 19 71 101]
 r=readtable(out+"replay"+seed+"_1.csv","TextType","string");
 f=readtable(out+"choice"+seed+".csv","TextType","string");
 t=[r;f];a=summ14(t);a.seed=repmat(seed,height(a),1);A=[A;a];
 for m=unique(t.method)'
 q=t(t.method==m,:);assert(height(q)==91&&numel(unique(q.id))==91&&sum(q.gt)==83711)
 for label=["010","other"]
 sub=contains(q.id,"_010_");if label=="other",sub=~sub;end
 b=q(sub,:);d=b.gt>0;u=b.tp./(b.gt+b.fp);
 vals=[sum(d) sum(b.tp>0) sum(u>=.1) sum(u>=.5) mean(u(d)) 2*sum(b.tp)/sum(b.tp+b.fp+b.gt) sum(b.tp) sum(b.fp)];
 G=[G;[table(seed,m,label) array2table(vals,'VariableNames',split("N hit i10 i50 mIoU F1 TP FP")')]];
 end
 end
end
writetable(A,out+"comparison.csv");writetable(G,out+"groups.csv")
end
