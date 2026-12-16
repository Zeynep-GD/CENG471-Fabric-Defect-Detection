function [F,x]=t2Features(raw,freq)
% Small physical feature stack inside the fabric: signed local brightness + weave energy.
% freq: 2-by-2 [fy fx] of the two strongest weave peaks, learned from normal images.
I=im2single(raw);gd=t2ROI(I);x=find(gd(1,:));J=I(:,x);
G=@(A,s)imgaussfilt(A,s,'Padding','symmetric');
B=G(J,24);S=sqrt(max(G((J-B).^2,24),1e-6));J=(J-B)./S;           % flatten light and contrast
[h,w]=size(J);[X,Y]=meshgrid(single(1:w),single(1:h));
F=zeros(h,w,4,'single');F(:,:,1)=G(J,1.2)-G(J,10);                % thread-scale brightness
F(:,:,2)=log(.05+G((J-G(J,3)).^2,2));                             % local roughness
for k=1:2
 c=J.*exp(-2i*pi*(freq(k,1)*Y+freq(k,2)*X));c=complex(G(real(c),3),G(imag(c),3));
 F(:,:,2+k)=log(.02+abs(c));                                      % amplitude of the normal weave wave (one-tap Gabor)
end
end
