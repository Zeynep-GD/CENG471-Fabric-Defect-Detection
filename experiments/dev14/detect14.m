function [mask,parts]=detect14(raw,ref)
% Development candidate. No image identity, annotation or defect code required.
[I,roi,guard,wide]=features14(raw);
s=defaultStep3Config();
[r,p]=fourierWeaveModel('apply',I,roi,ref.model,s.fourier);
score=computeStep3Score(ref.spec,I,roi,ref.hybrid,s,struct('residual',r,'periodic',p));
pp=s.fixedPostprocessing;
pp.useConfidenceFilter=true;
pp.smallMinAreaPx=10;
pp.strongPeakRatio=1.35;
pp.minMeanRatio=1.18;
h=postprocessStep2(score,ref.hybrid.threshold,roi,pp);
z=single(score/ref.hybrid.threshold);
v=wide/ref.widePeak;
[~,joined,wideMask]=local14(z,h,v,guard);
strong=imreconstruct(joined & ((v>=1.1) | (v>=.9 & z>=1.6)),joined);
local=strong | bwareaopen(joined,50);
ribbon=periodBreak(im2single(raw),guard);
mask=local | ribbon;
parts=struct('step4',h,'roi',guard,'local',local,'ribbon',ribbon, ...
    'balanced',strong | bwareaopen(joined,30) | ribbon, ...
    'simple',wideMask | ribbon,'processed',I,'hybridScore',z,'wideScore',v, ...
    'localSupport',joined,'wideSupport',wideMask);
end

function b=periodBreak(I,roi)
% Find the first clear minimum of vertical mean absolute difference.
K=I(:,round(.4*end):3:round(.85*end));
v=zeros(1,14);
for i=1:14
 v(i)=mean(abs(K(1+i:end,:)-K(1:end-i,:)),'all');
end
k=find(islocalmin(v)&(1:14)>=4,1);
b=false(size(I));
if isempty(k)||v(k)/max(v(1:k))>=.5,return;end
x=find(roi(1,:));J=I(:,x);
amp=imboxfilt(delta(J,round(k/2)),[9 9]);
amp=max(amp,.5*median(amp(:)));
% A missing repeat raises the mismatch. Neighboring lags test spacing changes.
q=delta(J,k)./amp;
z=delta(J,k+1)-delta(J,k-1);
z=abs(z-median(z,'all'))./amp;
masks=cell(1,3);
for j=[1 3]
 if j==1,S=q;else,S=z;end
 u=S(:,1:5:end);
 m=median(u(:));sigma=1.4826*median(abs(u(:)-m));
 band=false(size(I));
 band(:,x)=long14(S,max(m+6*sigma,.5));
 masks{j}=find(band);
end
b=ridge14(masks,size(I));
end

function s=delta(J,k)
v=imboxfilt(abs(J(1+k:end,:)-J(1:end-k,:)),[3 41],'Padding','symmetric');
s=padarray(padarray(v,[floor(k/2) 0],'replicate','pre'),[ceil(k/2) 0],'replicate','post');
end
