function frozenFair(method)
setupFair
refs=[];
if method=="gabor"
 cfg.gabor.referenceImageIds=C.image_id;refs=calibrateGabor(cfg);
elseif method=="glcm"
 cfg.glcm.referenceImageIds=C.image_id;refs=calibrateGLCM(cfg);
end
old=readtable("../independent16/"+method+".csv",'TextType','string');
for j=1:height(E)
 row=E(j,:);raw=imread(fullfile(root,row.image_path));ref=[];
 if ~isempty(refs),ref=refs([refs.fabricType]==row.fabric_type);end
 timer=tic;
 a=runDetection(raw,method,cfg,ref);sec=toc(timer);
 [~,~,roi]=features14(raw);
 g=false(size(raw));if row.is_defective,g=imread(fullfile(root,row.mask_path))>0;end
 r(j,1)=measureFair(row.image_id,method+"_old",a.mask,g,sec);
 r(j,2)=measureFair(row.image_id,method+"_clip",a.mask&roi,g,NaN);
 assert(old.id(j)==row.image_id && old.tp(j)==r(j,1).tp && old.fp(j)==r(j,1).fp)
end
writetable(struct2table(r(:)),method+"_old.csv")
end
