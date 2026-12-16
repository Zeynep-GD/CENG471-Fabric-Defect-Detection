function panel16(id,raw,g,z,v,S,u,b,guard)
focus=g;if ~any(g(:)),focus=b;end
if ~any(focus(:)),return;end
[y,x]=find(focus);cx=round((min(x)+max(x))/2);cy=round((min(y)+max(y))/2);
width=min(size(g,2),max([160 max(x)-min(x)+65 2*(max(y)-min(y)+33)]));height=min(256,round(width/2));
a=max(1,min(size(g,2)-width+1,cx-floor(width/2)));c=max(1,min(257-height,cy-floor(height/2)));
X=a:a+width-1;Y=c:c+height-1;
J=raw(Y,X);G=g(Y,X);B=b(Y,X);U=u(Y,X);
R=repmat(J,1,1,3);O=R;
O=paint(O,~guard(Y,X),[35 44 67]);O=paint(O,G&~B,[0 203 255]);O=paint(O,B&~G,[255 70 45]);O=paint(O,B&G,[75 255 70]);
Q=paint(R,bwperim(G),[0 245 255]);
sc=@(x) im2uint8(ind2rgb(uint8(min(255,170*x(Y,X))),turbo(256)));
D=paint(R,U,[254 193 35]);
sep=uint8(ones(height,3,3)*255);
out=[];for im={R,Q,sc(z),sc(v),sc(S),D,O}
 f=im{1};sf=min(300/width,150/height);f=imresize(f,sf,'nearest');
 tile=uint8(ones(152,302,3)*22);y0=floor((152-size(f,1))/2);tile(y0+(1:size(f,1)),1+(1:size(f,2)),:)=f;out=[out tile];
end
imwrite(out,"panels/"+id+".png")
if width>500
 imwrite([R;Q;O],"panels/"+id+"_full.png")
end
end
function I=paint(I,reg,color)
for k=1:3,A=I(:,:,k);A(reg)=color(k);I(:,:,k)=A;end
end
