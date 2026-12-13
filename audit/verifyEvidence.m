function verifyEvidence
% Verify the published figures directly from the development CSVs, without PNGs.
c=readtable('audit/cal.csv','Delimiter',',','ReadVariableNames',true,'TextType','string','ExpectedNumVariables',6);
e=readtable('audit/eval.csv','TextType','string');
ids=[c.image_id;e.image_id];
assert(height(c)==56 && height(e)==91 && numel(unique(ids))==147)
assert(all([c.split;e.split]=="dev") && ~any(c.is_defective) && sum(e.is_defective)==63)
expected=[300 50 28;59 18 28;0 0 16;844 20 4;1535 42 1;2169 40 3];
names=["baseline","gabor","glcm","improved","control","pilot"];
for i=1:numel(names)
 a=readtable("audit/"+names(i)+".csv",'TextType','string');
 if i==6,a=a(a.k==2 & a.t==1,:);end
 a=sortrows(a,'id');
 assert(isequal(a.id,sort(e.image_id)))
 if i==1,gt=a.gt;end
 assert(isequal(gt,a.gt) && sum(gt)==83711 && nnz(gt)==63)
 f=2*sum(a.tp)/sum(gt+a.tp+a.fp);
 hit=nnz(a.tp); alarm=nnz(gt==0 & a.fp>0);
 fprintf('%s %.4f %d/63 %d/28\n',names(i),f,hit,alarm)
 assert(isequal([round(1e4*f) hit alarm],expected(i,:)))
 if i==4,assert(sum(a.lost)==1971 && sum(a.leftfp)==69759 && sum(a.fp)==71426);end
 if i==6,assert(sum(a.lost)==6602 && nnz(gt>0 & gt==a.lost)==5);end
end
disp('PASS verifyEvidence')
end
