function a2_data
% Dataset and annotation audit, development rows only.
[c,e,d]=auditSetup(42);T=table;
for j=1:height(d)
 r=d(j,:);raw=imread(r.image_path);I=im2double(raw);g=readGT(r,size(raw));
 src=0;gray=0;white=0;
 if r.is_defective
  p="dataset/ground_truth/"+r.image_id+"_mask";q=p+".png";if ~isfile(q),q=p+["1.png","2.png"];end
  u=false(size(g));for f=q,v=imread(f);v=v(:,:,1);u=u|v>0;gray=gray+nnz(v>0&v<255);white=white+nnz(v==255);end
  src=isequal(u,g);
 end
 roi=detectEdgeConnectedROIv2Step4(preprocessImage(raw,defaultConfig()),defaultStep1ROIConfig(),true);
 guard=edge14(im2single(raw),roi);
 J=imgaussfilt(I,2);sg=0;sd=0;bw=0;bh=0;x0=0;y0=0;nR=0;
 if any(g(:))
  ring=imdilate(g,strel('disk',25))&~imdilate(g,strel('disk',4));
  m=median(J(ring));s=1.4826*mad1(J(ring));
  sg=max(abs(J(g)-m))/s;sd=abs(mean(I(g))-mean(I(ring)))/std(J(ring));
  [y,x]=find(g);bw=max(x)-min(x)+1;bh=max(y)-min(y)+1;x0=min(x);y0=min(y);cc=bwconncomp(g);nR=cc.NumObjects;
 end
 fabric=I(:,find(guard(1,:)));
 T=[T;table(r.image_id,r.fabric_type,r.is_defective,size(raw,2),src,gray,white,nnz(g),nR,x0,y0,bw,bh,sg,sd,find(guard(1,:),1),find(roi(1,:),1),size(raw,2)-find(guard(1,:),1,'last'),nnz(g&~guard),mean(fabric(:)),std(fabric(:)),mean(abs(diff(fabric)),'all'), ...
 'VariableNames',{'id','fabric','def','W','maskOK','grayPx','whitePx','gt','nReg','x0','y0','bw','bh','peakCNR','meanCNR','guardL','roiL','cutR','gtLost','mean','std','vgrad'})];
end
writetable(T,'audit/indep16/a2_data.csv')
end
function m=mad1(x),m=median(abs(x-median(x)));end
