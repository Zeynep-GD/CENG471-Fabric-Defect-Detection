function [roi,cut]=edge14(I,roi,bothSides)
% Require an edge-connected low-texture band followed by a radiometric step.
W=size(I,2);cut=[0 0];p=movmean(mean(I),5);f=movmean(mean(abs(diff(I))),15);f=f/median(f(round(.4*W):round(.8*W)));
if nargin<3,bothSides=false;end
for k=1:(1+bothSides)
 if k==2,p=fliplr(p);f=fliplr(f);end
 if median(f(1:16))>.5,continue;end
 ix=find(movsum(f>.55,[0 19])>=16,1);
 if isempty(ix)||ix<25||ix>.35*W,continue;end
 a=abs(p(9:end)-p(1:end-8));[v,j]=max(a(1:ix));
 if v<.05||median(f(1:j))>.55,continue;end
 cut(k)=j+24;
 if k==1,roi(:,1:cut(k))=false;else,roi(:,end-cut(k)+1:end)=false;end
end
end
