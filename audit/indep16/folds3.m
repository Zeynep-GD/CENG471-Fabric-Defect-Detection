function k=folds3(d)
% 3 disjoint groups of 4 normals per fabric (seed fixed before looking at any result).
k=zeros(height(d),1);s=rng;rng(2026,'twister');
for f=unique(d.fabric_type)',i=find(d.fabric_type==f&~d.is_defective);i=i(randperm(12));k(i)=ceil((1:12)'/4);end
rng(s);
end
