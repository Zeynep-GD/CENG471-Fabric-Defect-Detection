function controlROI
addpath src config experiments
d=readtable('dataset/manifest.csv','TextType','string');d=d(d.split=="dev",:);
[c,e]=splitGaborDevelopment(d,42); cfg=defaultConfig;T=table;F=table;
for f=unique(c.fabric_type)'
 n=c(c.fabric_type==f,:);a=cell(8,1);b=a;
 for j=1:8
 raw=imread(n.image_path(j));I=preprocessImage(raw,cfg);raw=im2single(raw);[s,r]=improvedScore(I,cfg);
 a{j}=single(s(r));[s,cut]=scoreA(I,raw);b{j}=reshape(single(s(:,cut+1:end)),[],1);
 end
 x=sort(vertcat(a{:}));y=sort(vertcat(b{:}));old=x(ceil(.9999*numel(x)));new=y(ceil(.9999*numel(y)));
 F=[F;table(f,old,new)];
 for j=find(e.fabric_type==f)'
 id=e.image_id(j); raw=imread(e.image_path(j));I=preprocessImage(raw,cfg);raw=im2single(raw);
 s=scoreA(I,raw);p=postprocessMask(s>double(new),cfg);
 g=false(size(I));if e.is_defective(j),g=imread(e.mask_path(j))>0;end
 gt=nnz(g);tp=nnz(g&p);fp=nnz(~g&p);
 T=[T;table(id,gt,tp,fp)];
 end
end
disp(F);writetable(F,'audit/thresholds.csv');writetable(T,'audit/control.csv')
disp([sum(T.tp>0),sum(T.fp>0&T.gt==0),sum(T.tp),sum(T.fp),2*sum(T.tp)/sum(T.gt+T.tp+T.fp)])
end
function [s,cut]=scoreA(I,raw)
% Use original intensities for the exact A boundary via caller-supplied raw image.

F=[mean(raw);std(raw,0,1);mean(abs(diff(raw)))];
F=movmean(F,12,2); w=size(I,2);center=median(F(:,round(.4*w):end),2);
flags=any(abs(F-center)>[.055;.32*center(2);.32*center(3)],1);
last=find(movsum(flags,20)>13 & (1:w)<.35*w,1,'last');
if isempty(last),last=0;end
cut=last+32;J=I(:,cut+1:end);
s=zeros(size(I));s(:,cut+1:end)=abs(imgaussfilt(J,2,'Padding','symmetric')-imgaussfilt(J,8,'Padding','symmetric'));
end
