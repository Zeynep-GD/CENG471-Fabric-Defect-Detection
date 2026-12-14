function b=long14(S,t)
b=false(size(S));if t<=0||max(S(:))<=t,return;end
r=imreconstruct(S>t,S>.70*t);cc=bwconncomp(r);
for i=1:cc.NumObjects
 a=cc.PixelIdxList{i};[~,x]=ind2sub(size(S),a);
 if max(x)-min(x)>=150 && numel(x)>350,b(a)=true;end
end
end
