function R=t2Fit(rows)
% rows: normal images of ONE fabric. Learns weave frequencies, covariance per support, limits.
z=0;for i=1:height(rows)
 I=im2single(imread(rows.image_path(i)));gd=t2ROI(I);x=find(gd(1,:));
 for a=x(1):256:x(end)-255,p=I(:,a:a+255);z=z+abs(fftshift(fft2(p-mean(p(:))))).^2;end
end
[fx,fy]=meshgrid((-128:127)/256);r=hypot(fx,fy);z(r<.08|fy<0|(fy==0&fx<0))=0;R.freq=zeros(2);
for k=1:2,[~,i]=max(z(:));R.freq(k,:)=[fy(i) fx(i)];z(hypot(fx-fx(i),fy-fy(i))<.035)=0;end
S=t2Supports;n=size(S,1);C=cell(1,n);for s=1:n,C{s}=0;end;A=cell(height(rows),1);
for i=1:height(rows),A{i}=t2Features(imread(rows.image_path(i)),R.freq);
 for s=1:n,P=t2Pool(A{i},S(s,:));Q=reshape(P(1:3:end,1:3:end,:),[],size(P,3));C{s}=C{s}+cov(double(Q))/height(rows);end
end
for s=1:n,R.iC{s}=inv(C{s}+1e-6*eye(size(C{s})));end
for i=1:height(rows),for s=1:n,D=t2Dist(t2Pool(A{i},S(s,:)),R.iC{s});R.mx(i,s)=max(D(:));R.mxIn(i,s)=max(D(13:end-12,:),[],'all');end,end
R.center=median(R.mx);
end
