function t=mrow(id,fab,def,method,m,g)
% Own metric implementation: counts, regions, size-aware overlap.
TP=nnz(m&g);FP=nnz(m&~g);FN=nnz(g&~m);gt=nnz(g);pr=nnz(m);
cg=bwconncomp(g,8);cp=bwconncomp(m,8);
rh=sum(cellfun(@(x)any(m(x)),cg.PixelIdxList));
r10=0;for a=cg.PixelIdxList,r10=r10+(mean(m(a{1}))>=.1);end
fpr=sum(cellfun(@(x)~any(g(x)),cp.PixelIdxList));
near=0;if gt&&pr,D=bwdist(g);near=min(D(m));end
t=table(string(id),string(fab),logical(def),string(method),gt,pr,TP,FP,FN,TP/max(1,TP+FP+FN),cg.NumObjects,rh,r10,cp.NumObjects,fpr,double(near), ...
 'VariableNames',{'id','fabric','def','method','gt','pred','tp','fp','fn','iou','gtReg','gtRegHit','gtRegHit10','predReg','fpReg','dist'});
end
