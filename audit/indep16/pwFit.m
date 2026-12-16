function R=pwFit(rows)
% Average windowed power spectrum of normal fabric, from 8 sound images of one fabric.
n=256;w=hann1(n)*hann1(n)';S=0;m=0;
for i=1:height(rows)
 J=pwFlat(imread(rows.image_path(i)));
 for a=1:128:size(J,2)-n+1,p=J(:,a:a+n-1);S=S+abs(fft2((p-mean(p(:))).*w)).^2;m=m+1;end
end
S=S/m/sum(w(:).^2);S=fftshift(S);S=imgaussfilt(S,1,'Padding','circular');
R.S=S+1e-3*mean(S(:));
end
function h=hann1(n),h=.5-.5*cos(2*pi*(0:n-1)'/(n-1));end
