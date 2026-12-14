function cache14(bothSides)
if nargin<1,bothSides=false;end
[c,e,d]=loadDevSplitStep1(pwd);out="results/metrics/dev14/";edge=table;L=table;
for i=1:height(d)
 t=d(i,:);I=im2single(imread(t.image_path));id=t.image_id;
 [roi,di]=detectEdgeConnectedROIv2Step4(preprocessImage(imread(t.image_path),defaultConfig),[],true);
 old=find(roi(1,:),1);R=edge14(I,roi,bothSides);x=find(R(1,:));first=x(1);last=x(end);
 J=I(:,x);v=abs(imgaussfilt(J,3,'Padding','symmetric')-imgaussfilt(J,12,'Padding','symmetric'));
 z=v(1:4:end,1:4:end);mu=median(z(:));sd=max(.001,1.4826*median(abs(z(:)-mu)));
 W=imboxfilt(abs(v-mu)/sd,[5 5],'Padding','symmetric');
 peak=max(W(:));edge=[edge;table(id,old,first,last,peak)];
 K=I(:,round(.4*end):3:round(.85*end));V=zeros(1,14);
 for k=1:14,V(k)=mean(abs(K(1+k:end,:)-K(1:end-k,:)),'all');end
 L=[L;table(id,V)];
 save(out+id+"_raw.mat",'first','last','W','-v6')
end
writetable(edge,out+"guard.csv");save(out+"lags.mat",'L');
end
