function refs = fit14(c, root)
% Fit only from verified, defect-free development rows.
if nargin < 2, root = pwd; end
assert(~isempty(c) && all(c.split=="dev") && ~any(c.is_defective))
s=defaultStep3Config();
dog=struct('name',"DoG_2_8_Orig",'family',"dog_single",'sigmaSmall',2,'sigmaLarge',8);
fftCue=struct('name',"F2_Fourier_ResSmooth1",'family',"fourier_residual_mag",'smoothSigmaPx',1);
spec=struct('name',"E08_F2_plus_DoG28_RMS",'family',"cue_fusion",'fusionMode',"rms",'cues',{{fftCue,dog}});
for f=unique(c.fabric_type)'
 rows=c(c.fabric_type==f,:);assert(height(rows)==8)
 key=char("f_"+f); peak=0;
 for i=1:8
  [a(i).I,a(i).roi,~,w]=features14(imread(fullfile(root,rows.image_path(i))));
  a(i).fabricType=f;
  peak=max(peak,max(w(:)));
 end
 model.(key)=fourierWeaveModel('fit',{a.I},{a.roi},s.fourier);
 for i=1:8
  [r,p]=fourierWeaveModel('apply',a(i).I,a(i).roi,model.(key),s.fourier);
  a(i).fourier=struct('residual',r,'periodic',p);
 end
 rd=calibrateStep3(dog,a,s,model);
 rf=calibrateStep3(fftCue,a,s,model);
 rh=calibrateStep3(spec,a,s,model,{rf,rd});
 refs.(key)=struct('hybrid',rh.(key),'spec',spec,'model',model.(key), ...
     'widePeak',peak,'referenceIDs',rows.image_id);
 disp("Calibrated "+f)
end
end
