function a4_stages
% Where does each GT disappear inside the frozen detector? Same functions, same refs.
[c,e,d]=auditSetup(42);C=string(getenv('AUDIT_CACHE'));R=load(fullfile(C,'refs42.mat'));ri=R.ri;
s=defaultStep3Config();pp=s.fixedPostprocessing;pp.useConfidenceFilter=true;pp.smallMinAreaPx=10;pp.strongPeakRatio=1.35;pp.minMeanRatio=1.18;
T=table;
for j=1:height(e)
 r=e(j,:);raw=imread(r.image_path);g=readGT(r,size(raw));ref=ri(string({ri.fabricType})==r.fabric_type).dualStrict;
 [I,roi,gd,wide]=features14(raw);[fr,p]=fourierWeaveModel('apply',I,roi,ref.model,s.fourier);
 S=computeStep3Score(ref.spec,I,roi,ref.hybrid,s,struct('residual',fr,'periodic',p));z=S/ref.hybrid.threshold;v=wide/ref.widePeak;
 raw1=z>1&roi;h=postprocessStep2(S,ref.hybrid.threshold,roi,pp);[core,joined,wm]=local14(single(z),h,v,gd);
 strong=imreconstruct(joined&((v>=1.1)|(v>=.9&z>=1.6)),joined);loc=strong|bwareaopen(joined,50);
 [m,q]=detect14(raw,ref);rib=q.ribbon;assert(isequal(m,loc|rib))
 in=gd;in(~gd)=false;zz=z;zz(~gd)=0;vv=v;vv(~gd)=0;
 n=@(b)nnz(b&g);f=@(b)nnz(b&~g);
 % oracle thresholds on each score map (best IoU any global threshold can give)
 [oz,tz]=oracle(zz,g);[ov,tv]=oracle(vv,g);
 bg=gd&~imdilate(g,strel('disk',15));
 T=[T;table(r.image_id,r.fabric_type,r.is_defective,nnz(g),nnz(g&~gd),n(raw1&gd),n(h&gd),n(core),n(v>1),n(wm),n(joined),n(strong),n(loc),n(rib),n(m),f(raw1&gd),f(h&gd),f(joined),f(loc),f(rib),f(m), ...
  mx(zz,g),mx(vv,g),mx(zz,bg),mx(vv,bg),oz,tz,ov,tv,nnz(m&g)/max(1,nnz(m|g)), ...
 'VariableNames',{'id','fabric','def','gt','lostROI','zRaw','zPP','core','vRaw','wideM','joined','strong','local','ribbon','final','fpZraw','fpPP','fpJoined','fpLocal','fpRib','fpFinal','zGT','vGT','zBG','vBG','oraZ','oraZt','oraV','oraVt','iou'})];
 save(fullfile(C,r.image_id+"_maps.mat"),'zz','vv','gd','rib','loc','joined');
end
writetable(T,'audit/indep16/a4_stages.csv')
end
function y=mx(s,m),y=max([0;double(s(m))]);end
function [b,t]=oracle(s,g)
b=0;t=NaN;if ~any(g(:)),return;end
for u=quantile(double(s(g)),0:.05:.95)
 k=nnz(s>=u&g)/nnz(s>=u|g);if k>b,b=k;t=u;end
end
end
