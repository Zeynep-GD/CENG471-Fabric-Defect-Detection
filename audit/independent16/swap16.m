init16
load refs7.mat
for j=1:height(B)
 row=B(j,:);id=row.image_id;raw=imread(fullfile(root,row.image_path));
 ref=refs([refs.fabricType]==row.fabric_type);
 [b,p]=detect14(raw,ref.dualStrict);
 g=false(size(raw));if row.is_defective,g=imread(fullfile(root,row.mask_path))>0;end
 rr(j)=counts16(id,b,g,p.roi);
 if mod(j,10)==0,disp(j);end
end
writetable(struct2table(rr),'swap7.csv')
