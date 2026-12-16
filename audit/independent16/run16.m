init16
load refs42.mat
if ~isfolder('maps'),mkdir('maps');end
for j=1:height(E)
 row=E(j,:);id=row.image_id;disp(id)
 ref=refs([refs.fabricType]==row.fabric_type);
 raw=imread(fullfile(root,row.image_path));
 assert(isa(raw,'uint8') && ismatrix(raw));
 [b,p]=detect14(raw,ref.dualStrict);
 R=runDetection(raw,'improved',cfg,ref);
 assert(isequal(b,R.mask)&&R.stats.totalAreaPx==nnz(b)&&isequal(p.roi,R.roi))
 p=rmfield(p,{'processed','balanced','simple'});
 save("maps/"+id+".mat",'p','b','-v6')
 g=false(size(b));if row.is_defective,g=imread(fullfile(root,row.mask_path))>0;end
 rows(j)=counts16(id,b,g,p.roi);
end
writetable(struct2table(rows),'dual.csv')
