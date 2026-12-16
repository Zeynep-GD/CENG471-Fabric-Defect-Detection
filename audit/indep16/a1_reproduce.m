function a1_reproduce
% Re-run the four shipped methods through runDetection on the 91 dev frames.
[c,e,~,C]=auditSetup(42);cfg=defaultConfig();
g1=cfg;g1.gabor.referenceImageIds=c.image_id;rg=calibrateGabor(g1);
g2=cfg;g2.glcm.referenceImageIds=c.image_id;rl=calibrateGLCM(g2);
ri=calibrateFinalImproved(c,pwd);save(fullfile(C,'refs42.mat'),'rg','rl','ri')
auditSetup;T=table;
for j=1:height(e)
 r=e(j,:);raw=imread(r.image_path);g=readGT(r,size(raw));M=struct;
 for m=["baseline","gabor","glcm","improved"]
  ref=[];
  switch m
   case "gabor",ref=rg(string({rg.fabricType})==r.fabric_type);
   case "glcm",ref=rl(string({rl.fabricType})==r.fabric_type);
   case "improved",ref=ri(string({ri.fabricType})==r.fabric_type);
  end
  o=runDetection(raw,m,cfg,ref);M.(m)=o.mask;
  t=mrow(r.image_id,r.fabric_type,r.is_defective,m,o.mask,g);t.sec=o.runtimeSec;t.peakgt=max([0;double(o.score(g))]);T=[T;t];
 end
 save(fullfile(C,r.image_id+"_masks.mat"),'-struct','M');
end
writetable(T,'audit/indep16/a1_permethod.csv')
end
