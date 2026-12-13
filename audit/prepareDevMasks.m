function prepareDevMasks
% Reproduce the audited positive-gray rule for the 63 development annotations.
% Fail closed on a different archive. Never replace an existing mask.
d=readtable('dataset/manifest.csv','TextType','string');
d=d(d.split=="dev" & d.is_defective==1,:);
known=readtable('audit/improved.csv','TextType','string');
known=known(known.gt>0,:);
assert(height(d)==63 && isequal(sort(d.image_id),sort(known.id)))
if ~isfolder('dataset/ground_truth_binary'),mkdir('dataset/ground_truth_binary');end
for j=1:height(d)
 id=d.image_id(j); row=known(known.id==id,:);
 dest="dataset/ground_truth_binary/"+id+"_mask.png";
 assert(d.mask_path(j)==dest)
 prefix="dataset/ground_truth/"+id+"_mask";
 files=prefix+".png";
 if ismember(id,["0044_019_04","0097_030_03"]),files=prefix+["1.png","2.png"];end
 g=false(row.H,row.W);
 for file=files
  [gray,map,alpha]=imread(file);
  assert(isempty(map)&&isa(gray,'uint8')&&isequal(size(gray),size(g))&&all(alpha(:)>0))
  g=g | gray>0;
 end
 assert(nnz(g)==row.gt)
 if ~isfile(dest),imwrite(g,dest);end
 assert(isequal(g,imread(dest)))
end
disp("Verified all 63 development masks")
end
