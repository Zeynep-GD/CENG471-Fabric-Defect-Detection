function a2_sheets
% Normal strips per fabric (guard start drawn in red) and GT crops, dev only.
[~,~,d]=auditSetup(42);
for f=unique(d.fabric_type)'
 n=d(d.fabric_type==f&~d.is_defective,:);S=[];
 for j=1:height(n)
  raw=imread(n.image_path(j));roi=detectEdgeConnectedROIv2Step4(preprocessImage(raw,defaultConfig()),defaultStep1ROIConfig(),true);
  gd=edge14(im2single(raw),roi);a=repmat(imresize(raw,[128 2048]),1,1,3);x=max(1,round(find(gd(1,:),1)/2));a(:,x:x+1,1)=255;a(:,x:x+1,2:3)=0;
  S=[S;a;zeros(6,2048,3,'uint8')];
 end
 imwrite(S,"audit/indep16/normals_"+f+".png")
end
