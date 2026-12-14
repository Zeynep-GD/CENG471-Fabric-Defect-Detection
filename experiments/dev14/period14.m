function period14
[c,e]=loadDevSplitStep1(pwd);out="results/metrics/dev14/";T=table;P=table;B=[];
for fab=unique(c.fabric_type)'
 t=[c(c.fabric_type==fab,:);e(e.fabric_type==fab,:)];V=zeros(8,14);
 for j=1:8
 I=im2single(imread(t.image_path(j)));J=I(:,1600:3:end);
 for k=1:14,V(j,k)=mean(abs(J(1+k:end,:)-J(1:end-k,:)),'all');end
 end
 v=median(V); k=find(islocalmin(v)&(1:14)>=4,1);if isempty(k),k=2;end
 ratio=v(k)/max(v(1:k));fprintf('%s lag %d ratio %.3f\n',fab,k,ratio);
 P=[P;table(fab,k,ratio)];L=zeros(8,2);
 for j=1:height(t)
 id=t.image_id(j);I=im2single(imread(t.image_path(j))); [roi,m]=detectEdgeConnectedROIv2Step4(preprocessImage(imread(t.image_path(j)),defaultConfig),[],true);
 band=m.transitionBandMask;A=zeros(size(I),'single');D=A;
 if ratio<.5
 x=find(roi(1,:));J=I(:,x);amp=max(v(1:k));
 E=imboxfilt(abs(J(1+k:end,:)-J(1:end-k,:)),[3 41],'Padding','symmetric');
 A(:,x)=padarray(padarray(E,[floor(k/2) 0],'replicate','pre'),[ceil(k/2) 0],'replicate','post')/amp;
 for h=[k-1 k+1]
 E=imboxfilt(abs(J(1+h:end,:)-J(1:end-h,:)),[3 41],'Padding','symmetric');
 D(:,x)=D(:,x)+(h-k)*padarray(padarray(E,[floor(h/2) 0],'replicate','pre'),[ceil(h/2) 0],'replicate','post')/amp;
 end
 D(:,x)=abs(D(:,x)-median(D(:,x),'all'));
 end
 if j<=8
 L(j,:)=[max(A(:)) max(D(:))];continue
 end
 thr=max(L);g=false(size(I));if t.is_defective(j),g=imread(t.mask_path(j))>0;end
 if ratio<.5
 save(out+id+"_lag.mat",'A','D','thr','-v6')
 end
 for mode=["lag","phase"]
 S=A;u=thr(1);if mode=="phase",S=D;u=thr(2);end
 for a=[.8 1]
 b=long14(S,u*a);T=[T;measure14(id,mode+a,b,g,roi,band)];
 end
 end
 if contains(id,"_010_")
 ix=1201:2000;B=[B;imresize([single(g(:,ix)) A(:,ix) D(:,ix)],.5)];
 end
 end
 disp(max(L))
end
imwrite(B,out+"phase.png");writetable(T,out+"lag.csv");writetable(P,out+"period.csv");summ14(T)
end
