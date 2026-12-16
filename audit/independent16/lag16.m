function [k,rate,S,Z,l,w,final]=lag16(raw,guard)
I=im2single(raw);K=I(:,round(.4*end):3:round(.85*end));
for i=1:14,a(i)=mean(abs(K(1+i:end,:)-K(1:end-i,:)),'all');end
k=find(islocalmin(a)&(1:14)>=4,1);rate=NaN;
S=zeros(size(raw),'single');Z=S;l=false(size(raw));w=l;final=l;
if isempty(k),k=0;return;end
rate=a(k)/max(a(1:k));
if rate>=.5,return;end
x=find(guard(1,:));J=I(:,x);amp=imboxfilt(dif(J,round(k/2)),[9 9]);amp=max(amp,.5*median(amp(:)));
q=dif(J,k)./amp;z=dif(J,k+1)-dif(J,k-1);z=abs(z-median(z,'all'))./amp;
for t=1:2
 if t==1,u=q;else,u=z;end
 v=u(:,1:5:end);m=median(v(:));th=max(.5,m+6*1.4826*median(abs(v(:)-m)));
 if t==1,S(:,x)=u/th;l(:,x)=long14(u,th);else,Z(:,x)=u/th;w(:,x)=long14(u,th);end
end
final=ridge14({find(l),[],find(w)},size(I));
end
function s=dif(J,k)
v=imboxfilt(abs(J(1+k:end,:)-J(1:end-k,:)),[3 41],'Padding','symmetric');
s=padarray(padarray(v,[floor(k/2) 0],'replicate','pre'),[ceil(k/2) 0],'replicate','post');
end
