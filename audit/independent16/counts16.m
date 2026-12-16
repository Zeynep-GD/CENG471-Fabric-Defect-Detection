function r=counts16(id,b,g,guard)
r.id=id;r.gt=nnz(g);r.tp=nnz(g&b);r.fp=nnz(~g&b);
r.out=nnz(~guard&b);r.left=nnz(b(:,1:512)&~g(:,1:512));r.n=nnz(b);
r.gc=0;r.pc=0;r.gh=0;r.ph=0;
cc=bwconncomp(b,8);r.pc=cc.NumObjects;
for i=1:r.pc,r.ph=r.ph+any(g(cc.PixelIdxList{i}));end
cc=bwconncomp(g,8);r.gc=cc.NumObjects;
for i=1:r.gc,r.gh=r.gh+any(b(cc.PixelIdxList{i}));end
r.iou=r.tp/(r.gt+r.fp);
end
