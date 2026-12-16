init16
for method=["baseline" "gabor" "glcm"]
 ref=[]; clear rows
 if method~="baseline"
  cfg.(method).referenceImageIds=C.image_id;
  if method=="glcm",refs=calibrateGLCM(cfg);else,refs=calibrateGabor(cfg);end
 end
 for j=1:height(E)
  row=E(j,:); id=row.image_id;
  if method~="baseline",ref=refs([refs.fabricType]==row.fabric_type);end
  raw=imread(fullfile(root,row.image_path));
  R=runDetection(raw,method,cfg,ref);
  [~,~,guard]=features14(raw);
  g=false(size(raw));if row.is_defective,g=imread(fullfile(root,row.mask_path))>0;end
  rows(j)=counts16(id,R.mask,g,guard);
  
  if mod(j,20)==0,disp(method+" "+j);end
 end
 writetable(struct2table(rows),method+".csv")
end
