function weave14
% Learn a vertical repeat from normals. Cache local changes for seed re-splits.
[~,~,d]=loadDevSplitStep1(pwd);out="results/metrics/dev14/";load(out+"lags.mat","L")
for fab=unique(d.fabric_type)'
 t=d(d.fabric_type==fab,:);ks=[];
 for seed=[42 7 19 71 101]
 c=splitGaborDevelopment(d,seed);v=median(L.V(ismember(L.id,c.image_id(c.fabric_type==fab)),:));
 k=find(islocalmin(v)&(1:14)>=4,1);
 if ~isempty(k)&&v(k)/max(v(1:k))<.5,ks=[ks k];end
 end
 if isempty(ks),continue;end
 for k=reshape(unique(ks),1,[])
 fprintf('%s p=%d\n',fab,k);
 for j=1:height(t)
 id=t.image_id(j);load(out+id+"_raw.mat","first","last");I=im2single(imread(t.image_path(j)));J=I(:,first:last);
 C=lagmap(J,k);M=min(lagmap(J,k-1),lagmap(J,k+1));M=min(M,min(lagmap(J,k+2),lagmap(J,k-2)));
 amp=lagmap(J,round(k/2));amp=imboxfilt(amp,[9 9]);
 % Test a normalized mismatch and a relative preference for a new period.
 U=C./max(amp,.4*median(amp(:)));V=(C-M)./max(C+M,.02);
 W=C./max(.01,median(C(:)));
 S=cat(3,U,V,W);peak=max(S,[],[1 2]);
 save(out+id+"_p"+k+".mat",'S','peak','-v6')
 end
 end
end
end
function s=lagmap(J,k)
v=imboxfilt(abs(J(1+k:end,:)-J(1:end-k,:)),[3 41],'Padding','symmetric');
s=padarray(padarray(v,[floor(k/2) 0],'replicate','pre'),[ceil(k/2) 0],'replicate','post');
end
