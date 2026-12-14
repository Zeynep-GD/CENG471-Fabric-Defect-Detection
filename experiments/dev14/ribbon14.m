function ribbon14
% No GT in period selection. Use the scan's own central texture.
[~,~,d]=loadDevSplitStep1(pwd);out="results/metrics/dev14/";load(out+"lags.mat","L");T=table;
for i=1:height(d)
 id=d.image_id(i);v=L.V(L.id==id,:);k=find(islocalmin(v)&(1:14)>=4,1);
 I=im2single(imread(d.image_path(i)));load(out+id+"_raw.mat","first","last");
 roi=false(size(I));roi(:,first:last)=true;J=I(:,first:last);Q=zeros(size(J),'single');Z=Q;
 ratio=1;
 if ~isempty(k),ratio=v(k)/max(v(1:k));end
 if ratio<.5
 C=delta(J,k);A=imboxfilt(delta(J,round(k/2)),[9 9]);Q=C./max(A,.5*median(A(:)));
 Z=abs(delta(J,k+1)-delta(J,k-1)-median(delta(J,k+1)-delta(J,k-1),'all'));
 Z=Z./max(A,.5*median(A(:)));
 end
 g=false(size(I));if d.is_defective(i),g=imread(d.mask_path(i))>0;end
 % Save sparse long bands only. Evaluate all dev normals, including calibration.
 masks=cell(1,4);
 for a=1:4
 b=false(size(I));
 if ratio<.5
 if a<=2,S=Q;else,S=Z;end
 u=S(:,1:5:end);m=median(u(:));s=1.4826*median(abs(u(:)-m));
 cut=max(m+6*s,.5);if mod(a,2)==0,cut=max(m+5*s,.4);end
 w=long14(S,cut);b(:,first:last)=w;
 end
 masks{a}=find(b);
 T=[T;[measure14(id,"R"+a,b,g,roi,[]) table(ratio)]];
 end
 save(out+id+"_r.mat","masks","ratio")
end
writetable(T,out+"ribbon.csv");summ14(T)
end
function s=delta(J,k)
v=imboxfilt(abs(J(1+k:end,:)-J(1:end-k,:)),[3 41],'Padding','symmetric');
s=padarray(padarray(v,[floor(k/2) 0],'replicate','pre'),[ceil(k/2) 0],'replicate','post');
end
