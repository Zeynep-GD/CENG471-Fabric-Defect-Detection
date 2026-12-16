function out=compactFair(raw,B,col)
t.left=find(col,1);t.right=find(col,1,'last');
out=edgesT(B,imgaussfilt(single(raw),1,'Padding','symmetric'),t,.65);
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
