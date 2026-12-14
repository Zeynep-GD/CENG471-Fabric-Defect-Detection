function b=ridge14(masks,sz)
% Keep a long disruption if the lag-asymmetry cue supports it, or
% coordinates have a strong linear trend. Thin narrow responses vertically.
r=false(sz);r(masks{1})=true;w=false(sz);w(masks{3})=true;
cc=bwconncomp(r);b=false(sz);thick=b;
for a=cc.PixelIdxList
 ix=a{1};[y,x]=ind2sub(sz,ix);span=max(x)-min(x);
 if span<350 || span<4*(max(y)-min(y)),continue;end
 rho=corrcoef(x,y);
 if mean(w(ix))>=.2 || abs(rho(1,2))>=.9
  if numel(ix)/span>=15,thick(ix)=true;else,b(ix)=true;end
 end
end
b=imerode(b,true(5,1)) | imclose(thick,true(9,1));
end
