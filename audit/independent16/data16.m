init16
clear U
for j=1:height(D)
 row=D(j,:);id=row.image_id;I=imread(fullfile(root,row.image_path));
 assert(isa(I,'uint8')&&ismatrix(I)&&size(I,1)==256)
 [~,roi,guard,wide]=features14(I);
 [k,ratio]=lag16(I,guard);
 core=double(I(:,round(.45*end):round(.85*end)));
 r=struct('id',id,'cal',ismember(id,C.image_id),'W',size(I,2),'mean',mean(core(:)),'std',std(core(:)),...
 'left',find(guard(1,:),1)-1,'maxWide',max(wide(:)),'k',double(k),'ratio',double(ratio),'gt',0,'white',0,'partial',0,'gray',0,'nMask',0);
 md=java.security.MessageDigest.getInstance('SHA-256');
 r.hash=string(reshape(dec2hex(typecast(md.digest(typecast(I(:),'int8')),'uint8'))',1,[]));
 if row.is_defective
  assert(row.mask_path=="dataset/ground_truth_binary/"+id+"_mask.png")
  paths=fullfile(root,'dataset','ground_truth',id+"_mask");
  if ismember(id,["0044_019_04","0097_030_03"]),paths=paths+["1.png","2.png"];else,paths=paths+".png";end
  g=false(size(I));white=g;r.nMask=numel(paths);
  for file=paths
   [m,map,a]=imread(file);assert(isequal(size(m),size(I))&&isempty(map)&&all(a(:)>0)&&isa(m,'uint8'))
   r.partial=r.partial+any(a(:)<255);r.gray=r.gray+any(m(:)>0&m(:)<255);
   g=g|m>0;white=white|m==255;
  end
  r.gt=nnz(g);r.white=nnz(white);
  assert(r.gt>0 && isequal(g,imread(fullfile(root,row.mask_path))>0))
 end
 U(j)=r;
end
U=struct2table(U);assert(numel(unique(U.hash))==height(U))
writetable(U,'data.csv')
clear M
s=defaultStep3Config;
for seed=[42 7 19 71 101]
 load("refs"+seed+".mat")
 for i=1:numel(refs)
  model=refs(i).dualStrict;f=model.model;h=model.hybrid;
  H=ifftshift(fourierWeaveModel('mask',256,256,f,s.fourier));ix=[1 256:-1:2];
  M(i,find([42 7 19 71 101]==seed))=struct('seed',seed,'fabric',refs(i).fabricType,...
  'TF',h.subThresholds(1),'TD',h.subThresholds(2),'TH',h.threshold,'TW',model.widePeak,...
  'wavelength',f.dominantWavelengthPx(1),'suppressed',f.suppressedEnergyFrac,'symErr',max(abs(H-H(ix,ix)),[],'all'));
 end
end
writetable(struct2table(M(:)),'models.csv')
