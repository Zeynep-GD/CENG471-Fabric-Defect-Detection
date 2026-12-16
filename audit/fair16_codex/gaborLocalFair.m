function gaborLocalFair
setupFair
for fabric=unique(C.fabric_type)'
 cal=C(C.fabric_type==fabric,:);evalRows=E(E.fabric_type==fabric,:);
 pool=[]; maps=cell(height(cal),1);
 for j=1:height(cal)
  raw=imread(fullfile(root,cal.image_path(j)));
  [maps{j},~]=localFeatures(raw,cfg);
  sample=reshape(maps{j},[],12);pool=[pool;sample(1:16:end,:)];
 end
 center=mean(pool,1);scale=max(std(pool,1,1),1e-6);
 cut=0;
 for j=1:height(cal)
  S=score(maps{j},center,scale);
  lo=0;hi=max(S,[],'all');
  for q=1:11
   mid=(lo+hi)/2;
   if any(bwareaopen(S>mid,6,8),'all'),lo=mid;else,hi=mid;end
  end
  cut=max(cut,hi);
 end
 for j=1:height(evalRows)
  row=evalRows(j,:);raw=imread(fullfile(root,row.image_path));
  timer=tic;
  [F,cols]=localFeatures(raw,cfg);
  b=false(size(raw));b(:,cols)=bwareaopen(score(F,center,scale)>cut,6,8);
  elapsed=toc(timer);
  g=false(size(raw));if row.is_defective,g=imread(fullfile(root,row.mask_path))>0;end
  perImage(j)=measureFair(row.image_id,"gabor_local",b,g,elapsed);
 end
 if exist('T','var'), T=[T;struct2table(perImage)];else,T=struct2table(perImage);end
 fprintf('Gabor local fabric %s, threshold %.4f\n',fabric,cut);
 clear perImage
end
writetable(T,'gabor_local_cases.csv')
writetable(metricSummary(T),'gabor_local_scores.csv')
end
function S=score(F,center,scale)
Z=(F-reshape(center,1,1,[]))./reshape(scale,1,1,[]);
S=sqrt(mean(Z.^2,3));
end
function [F,cols]=localFeatures(raw,cfg)
[I,~,roi]=features14(raw);cols=roi(1,:);
padded=padarray(I(:,cols),[48 48],'symmetric');
F=extractGaborFeatures(padded,cfg);
F=single(F(49:end-48,49:end-48,:));
for k=1:size(F,3)
 channel=F(:,:,k);
 background=imboxfilt(channel,61,'Padding','symmetric');
 floorValue=max(1e-4,.1*median(background(:)));
 F(:,:,k)=log((channel+floorValue)./(background+floorValue));
end
end
