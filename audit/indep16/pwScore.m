function Z=pwScore(J,R,T)
% Prewhitened matched filter: H = template / normal power spectrum. Z has unit variance on normal weave.
% T: [sigmaY sigmaX] rows of Gaussian templates.
p=64;[h,w]=size(J);K=padarray(J,[p p],'symmetric');[H,W]=size(K);
[fx,fy]=meshgrid(((0:W-1)-floor(W/2))/W,((0:H-1)-floor(H/2))/H);
g=(-128:127)/256;Sp=interp2(g,g',log(R.S),min(fx,g(end)),min(fy,g(end)),'linear');Sp=exp(Sp);
F=fftshift(fft2(double(K)));Z=zeros(h,w,size(T,1),'single');
for k=1:size(T,1)
 t=exp(-2*pi^2*((T(k,1)*fy).^2+(T(k,2)*fx).^2));Q=t./Sp;
 r=real(ifft2(ifftshift(F.*Q)))/sqrt(mean(t(:).^2./Sp(:)));Z(:,:,k)=r(p+1:p+h,p+1:p+w);
end
end
