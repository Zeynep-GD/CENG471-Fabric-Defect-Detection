function h=halves(d)
% Design half (1) and check half (2) of the defective dev frames, stratified by defect code and fabric.
% Fixed before any alternative detector was scored on them.
h=zeros(height(d),1);s=rng;rng(471,'twister');key=extractBetween(d.image_id,6,8)+d.fabric_type;t=1;
for q=unique(key(d.is_defective==1))',i=find(key==q&d.is_defective==1);i=i(randperm(numel(i)));for j=i',h(j)=t;t=3-t;end,end
rng(s);
end
