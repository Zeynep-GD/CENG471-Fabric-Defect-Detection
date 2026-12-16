function [m,r]=sdogMask(M,x,sz,c,ch,kap,fr,lo)
% Simple alternative. Peak ratio per scale and sign against the median normal maximum c (3x2).
r=-inf(size(M,1),size(M,2),'single');s=zeros(size(r),'uint8');
for q=ch,for g=1:2,u=(3-2*g)*M(:,:,q)/c(q,g);k=u>r;r(k)=u(k);s(k)=g;end,end
b=false(size(r));
for g=1:2
 u=r.*(s==g);sd=u>kap;if ~any(sd(:)),continue;end
 b=b|imreconstruct(sd,u>lo*kap&u>=fr*imdilate(u,true(31)));
end
b=imfill(bwareaopen(b,12),'holes');m=false(sz);m(:,x)=b;
end
