function improvedFair
setupFair
prior=readtable('../target16_codex/cases42.csv','TextType','string');
for j=1:height(E)
 row=E(j,:);raw=imread(fullfile(root,row.image_path));
 ref=refs([refs.fabricType]==row.fabric_type).dualStrict;
 timer=tic;[base,p]=detect14(raw,ref);baseSec=toc(timer);
 timer=tic;candidate=refineImproved(raw,p);newSec=baseSec+toc(timer);
 g=false(size(base));if row.is_defective,g=imread(fullfile(root,row.mask_path))>0;end
 assert(~any(candidate&~p.roi,'all'))
 for k=1:2
  if k==1,b=base;name="base";sec=baseSec;else,b=candidate;name="marginAB";sec=newSec;end
  result(j,k)=measureFair(row.image_id,"improved_"+name,b,g,sec);
  original=prior(prior.id==row.image_id&prior.method==name,:);
  assert(height(original)==1 && original.tp==result(j,k).tp && original.fp==result(j,k).fp)
 end
end
T=struct2table(result(:));
writetable(T,'improved_cases.csv')
writetable(metricSummary(T),'improved_scores.csv')
end

function mask=refineImproved(raw,p)
local=p.local;
if ~any(local(:)) && ~any(p.ribbon(:))
 I=single(raw);
 J=imgaussfilt(I,1.25,'Padding','symmetric');
 z=p.hybridScore;z(~p.roi)=0;
 t.left=find(p.roi(1,:),1);t.right=find(p.roi(1,:),1,'last');
 cc=bwconncomp(bwareaopen(z>1,6)|p.localSupport);
 best=0;winner=[];
 for pixels=cc.PixelIdxList
  ix=pixels{1};[y,x]=ind2sub(size(I),ix);
  if numel(ix)>45||min(x)<t.left+12||max(x)>t.right-12,continue;end
  if max(x)-min(x)>20||max(y)-min(y)>20,continue;end
  P=max(z(ix));if P<1.3,continue;end
  [bg,sd]=surround(J,y,x,t);
  [mu,noise]=surround(I,y,x,t);
  d=(bg-mean(J(ix)))/sd;
  value=(mu-mean(I(ix)))/noise;
  if value>=.8 && d>=1.5 && value*P>best,best=value*P;winner=ix;end
 end
 [y,~]=ind2sub(size(I),winner);
 if all(y>4 & y<=size(I,1)-4),local(winner)=true;end
end
mask=compactFair(raw,local,p.roi(1,:))|p.ribbon;
end

function [bg,sd]=surround(J,y,x,t)
Y=max(1,min(y)-12):min(size(J,1),max(y)+12);
X=max(t.left,min(x)-12):min(t.right,max(x)+12);
A=J(Y,X);A=A((Y'<min(y)-3|Y'>max(y)+3)|(X<min(x)-3|X>max(x)+3));
bg=median(A);sd=max(2,1.4826*median(abs(A-bg)));
end
