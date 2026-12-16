function [m,names]=predictT(raw,t)
I=single(raw);B=false(size(I));B(t.local)=true;rib=false(size(I));rib(t.rib)=true;
z=zeros(size(I),'single');v=z;z(t.iz)=t.z;v(t.iv)=t.v;
u=false(size(B));u(t.u)=true;
% Evidence for compact points: signed local brightness against a textured ring.
J=imgaussfilt(I,1.25,'Padding','symmetric');
a=B;c=B;
rescue=B;best=0;winner=[];
cc=bwconncomp(bwareaopen(z>1,6)|u);
for px=cc.PixelIdxList
 ix=px{1};[y,x]=ind2sub(size(I),ix);
 if any(B(ix))||numel(ix)>85||min(x)<t.left+12||max(x)>t.right-12,continue;end
 if max(x)-min(x)>20||max(y)-min(y)>20,continue;end
 P=max(z(ix));W=max(v(ix));
 if P<1.25&&W<1,continue;end
 [bg,sd]=ring(J,y,x,t);d=(bg-mean(J(ix)))/sd;
 strong=P>=1.6||W>=1.05|| (P>=1.3&&W>=.85);
 [mu,noise]=ring(I,y,x,t);
 value=(mu-mean(I(ix)))/noise;
 if numel(ix)<=45 && P>=1.3 && value>=.8 && d>=1.5
  rescue(ix)=true;
  if value*P>best,best=value*P;winner=ix;end
 end
 if strong&&abs(d)>=3,a(ix)=true;end
 if (strong||P>=1.35||W>=1)&&d>=3,c(ix)=true;end
end
% Accumulate vertical evidence in overlapping 41-row windows, keep only persistent ridges.
D=imgaussfilt(I,[9 2])-imgaussfilt(I,[9 10]);
X=t.left+20:t.right-20;sample=D(1:4:end,X(1:4:end));s=max(1,1.4826*median(abs(sample(:)-median(sample(:)))));
Q=abs(D)/s;Q(:,1:X(1))=0;Q(:,X(end):end)=0;
cand=imboxfilt(single(Q>3),[41 3])>.65 & Q>=3 & Q==imdilate(Q,true(1,13));
L=false(size(B));cc=bwconncomp(imdilate(cand,true(9,3)));
for px=cc.PixelIdxList
 ix=px{1};ix=ix(cand(ix));[y,x]=ind2sub(size(I),ix);
 if numel(unique(y))<65||max(Q(ix))<5||max(x)-min(x)>30,continue;end
 if max(z(ix))>1||max(v(ix))>.9,L(ix)=true;end
end
line=imdilate(L,true(1,5)) & Q>2.5;
spot=edgesT(B,J,t,.5);spot2=edgesT(B,J,t,.35);
thread=threadsT(B,I,t);
band=rib;
if any(rib(:))
 roi=false(size(B));roi(:,t.left:t.right)=true;
 [~,~,S]=lag16(raw,roi);
 % Per-column boundary from the lag response relative to the local peak.
 mx=imdilate(S,true(15,1));
 band=imclose(rib & S>=.6*mx,true(1,7)) & roi;
end
combined=edgesT(c,J,t,.5);
m={B|rib,a|rib,c|rib,B|rib|line,spot|rib,spot2|rib,thread|rib,B|band,combined|rib,combined|rib|line};
names=["base","symmetric","dark","direction","half","third","thread","band","combined","plusLine"];
fallback=B;
if ~any(B(:)) && ~any(rib(:)),fallback(winner)=true;end
J1=imgaussfilt(I,1,'Padding','symmetric');
compact=edgesT(B,J1,t,.65);
final=threadsT(edgesT(fallback,J1,t,.65),I,t);
m=[m {rescue|rib,fallback|rib,compact|rib,final|rib}];
names=[names "rawContrast" "fallback" "compact" "selective"];
for floorScore=[1.5 2]
 guard=compact;
 if best>=floorScore && ~any(B(:)) && ~any(rib(:))
  guard=edgesT(fallback,J1,t,.65);
 end
 m{end+1}=guard|rib;
 names(end+1)="gate"+round(10*floorScore);
end
% Require the full four-pixel refinement margin for new evidence only.
[yy,~]=ind2sub(size(B),winner);
safe=B;
if all(yy>4 & yy<=size(B,1)-4),safe=fallback;end
m=[m {safe|rib,edgesT(safe,J1,t,.65)|rib}];
names=[names "marginA" "marginAB"];
end
function [bg,sd]=ring(J,y,x,t)
Y=max(1,min(y)-12):min(size(J,1),max(y)+12);X=max(t.left,min(x)-12):min(t.right,max(x)+12);
A=J(Y,X);A=A((Y'<min(y)-3|Y'>max(y)+3)|(X<min(x)-3|X>max(x)+3));
bg=median(A);sd=max(2,1.4826*median(abs(A-bg)));
end
function out=edgesT(B,J,t,frac)
out=B;
for px=bwconncomp(B).PixelIdxList
 ix=px{1};[y,x]=ind2sub(size(B),ix);
 if numel(ix)>150||max(x)-min(x)>21||max(y)-min(y)>21,continue;end
 [bg,sd]=ring(J,y,x,t);signD=sign(mean(J(ix))-bg);
 peak=max(signD*(J(ix)-bg));if peak<3*sd,continue;end
 if frac>.6 && (signD>0||numel(ix)>80),continue;end
 Y=max(1,min(y)-4):min(size(B,1),max(y)+4);X=max(t.left,min(x)-4):min(t.right,max(x)+4);
 R=signD*(J(Y,X)-bg);q=R>=max(frac*peak,2*sd);
 anchor=false(size(B));anchor(ix)=true;
 q=imreconstruct(q&anchor(Y,X),q);
 if nnz(q)>=4&&nnz(q)<=3*numel(ix)
  out(ix)=false;out(Y,X)=out(Y,X)|q;
 end
end
end
function out=threadsT(B,I,t)
out=B;J=imgaussfilt(I,[2 .85]);
for px=bwconncomp(B).PixelIdxList
 ix=px{1};[y,x]=ind2sub(size(B),ix);
 if max(y)-min(y)<40||max(y)-min(y)<2*(max(x)-min(x)),continue;end
 for row=unique(y)'
  xx=x(y==row);X=max(t.left,min(xx)-8):min(t.right,max(xx)+8);
  bg=median(J(row,X));p=J(row,xx)-bg;[pk,k]=max(abs(p));
  if pk<15,continue;end
  above=sign(p(k))*(J(row,X)-bg)>.5*pk;
  q=imreconstruct(X==xx(k),above);
  out(row,xx)=false;out(row,X(q))=true;
 end
end
end
