function replay14(seed,striped)
if nargin<2,striped=true;end
[c,e,d]=loadDevSplitStep1(pwd);
if seed~=42,[c,e]=splitGaborDevelopment(d,seed);end
assert(all(c.split=="dev")&&all(e.split=="dev")&&~any(c.is_defective))
folder="results/metrics/dev14/";
cfg=defaultConfig(); s=defaultStep3Config(); roiCfg=defaultStep1ROIConfig();
D=struct('name',"DoG_2_8_Orig",'family',"dog_single",'sigmaSmall',2,'sigmaLarge',8);
F=struct('name',"F2_Fourier_ResSmooth1",'family',"fourier_residual_mag",'smoothSigmaPx',1);
H=struct('name',"E08_F2_plus_DoG28_RMS",'family',"cue_fusion",'fusionMode',"rms",'cues',{{F,D}});
pp=s.fixedPostprocessing;pc=pp;pc.useConfidenceFilter=true;pc.standardMinAreaPx=20;pc.smallMinAreaPx=10;pc.strongPeakRatio=1.35;pc.minMeanRatio=1.18;
T=table; B=[];
for fab=unique(c.fabric_type)'
 key=char("f_"+fab); t=[c(c.fabric_type==fab,:);e(e.fabric_type==fab,:)];
 clear a
 for j=1:height(t)
 I=preprocessImage(imread(t.image_path(j)),cfg);
 [roi,diag]=detectEdgeConnectedROIv2Step4(I,roiCfg,striped);
 a(j).I=I;a(j).roi=roi;a(j).fabricType=fab;a(j).transitionBand=diag.transitionBandMask;
 end
 model=struct();model.(key)=fourierWeaveModel('fit',{a(1:8).I},{a(1:8).roi},s.fourier);
 for j=1:numel(a)
 [r,p]=fourierWeaveModel('apply',a(j).I,a(j).roi,model.(key),s.fourier);
 a(j).fourier=struct('residual',r,'periodic',p);
 end
 rd=calibrateStep3(D,a(1:8),s,model);rf=calibrateStep3(F,a(1:8),s,model);
 rh=calibrateStep3(H,a(1:8),s,model,{rf,rd});
 for j=9:numel(a)
 id=t.image_id(j);I=a(j).I;roi=a(j).roi;band=a(j).transitionBand;
 S=computeStep3Score(H,I,roi,rh.(key),s,a(j).fourier);h=postprocessStep2(S,rh.(key).threshold,roi,pc);
 z=single(S/rh.(key).threshold);
 SD=computeStep3Score(D,I,roi,rd.(key),s,a(j).fourier);dog=postprocessStep2(SD,rd.(key).threshold,roi,pp);
 SF=computeStep3Score(F,I,roi,rf.(key),s,a(j).fourier);four=bwareaopen(SF>rf.(key).threshold & roi,10);
 g=false(size(I));if t.is_defective(j),g=imread(t.mask_path(j))>0;end
 if striped
 cache=folder+"seed"+seed+"/";if ~isfolder(cache),mkdir(cache);end
 save(cache+id+".mat","roi","band","h","z","dog","four","-v6")
 if seed==42 && contains(id,"_010_")
 x=find(any(g),1);x=min(size(I,2)-599,max(1,x-35));u=im2uint8(I(:,x:x+599));B=[B;u uint8(g(:,x:x+599))*255];
 end
 end
 for name=["RMS","DoG","F2"]
 b=h;if name=="DoG",b=dog;elseif name=="F2",b=four;end
 T=[T;measure14(id,name,b,g,roi,band)];
 end
 end
 disp(fab)
end
if ~isempty(B),imwrite(B,folder+"large.png");end
writetable(T,folder+"replay"+seed+"_"+double(striped)+".csv");summ14(T)
end
