function a8_gtlimit
% How much do area and IoU move if the hand-drawn GT boundary shifts by one pixel?
[~,e]=auditSetup(42);e=e(e.is_defective==1,:);T=table;
for j=1:height(e)
 g=imread(e.mask_path(j))>0;a=nnz(g);p=nnz(imdilate(g,strel('disk',1,0)));q=nnz(imerode(g,strel('disk',1,0)));
 s=circshift(g,[1 1]);T=[T;table(e.image_id(j),a,(p-a)/a,(a-q)/a,a/p,nnz(g&s)/nnz(g|s),'VariableNames',{'id','gt','plus','minus','iouPlus','iouShift'})];
end
writetable(T,'audit/indep16/a8_gtlimit.csv');b=[0 20 50 300 2000 inf];
for i=1:5,t=T(T.gt>=b(i)&T.gt<b(i+1),:);fprintf('%g-%g n=%d area +1px %.2f  -1px %.2f IoU(+1px) %.2f IoU(shift 1,1) %.2f\n',b(i),b(i+1),height(t),median(t.plus),median(t.minus),median(t.iouPlus),median(t.iouShift));end
end
