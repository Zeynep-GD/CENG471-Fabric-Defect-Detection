function auditDev
addpath src config experiments
d=readtable('dataset/manifest.csv','TextType','string','ExpectedNumVariables',6);
d=d(d.split=="dev",:); d.fabric_type=compose("%02d",double(d.fabric_type));
cfg=defaultConfig; [c,e]=splitGaborDevelopment(d,42);
assert(height(c)==56 && height(e)==91 && ~any(ismember(e.image_id,c.image_id)))
writetable(c,'audit/cal.csv'); writetable(e,'audit/eval.csv')
for m=["improved","baseline","gabor","glcm"]
 disp(m); cfg.(m).referenceImageIds=c.image_id;
 switch m
 case "improved", refs=calibrateImproved(cfg);
 case "baseline", refs=[];
 case "gabor", refs=calibrateGabor(cfg);
 case "glcm", refs=calibrateGLCM(cfg);
 end
 save("audit/"+m+".mat","refs")
 T=table;
 for j=1:height(e)
 r=e(j,:); id=r.image_id; ref=[];
 if ~isempty(refs), ref=refs(string({refs.fabricType})==r.fabric_type); end
 detector=m;if m=="improved",detector="improved_legacy";end
 a=imread(r.image_path); o=runDetection(a,detector,cfg,ref);
 g=false(size(a)); mid=0; white=0; alpha=0;
 if r.is_defective
 p="dataset/ground_truth/"+id+"_mask";
 files=p+".png"; if ~isfile(files), files=p+["1.png","2.png"]; end
 for file=files
 [v,map,h]=imread(file); assert(isempty(map)&&isequal(size(a),size(v))&&all(h(:)>0))
 mid=mid+nnz(v>0 & v<255); white=white+nnz(v==255); alpha=alpha+~isempty(h);
 g=g|v>0;
 end
 assert(isequal(g,logical(imread(r.mask_path)))&&any(g(:)))
 end
 roi=detectFabricROIv2(o.processed,cfg); left=find(roi(1,:),1)-1;
 b=o.rawMask; u=imopen(b,strel('disk',1,0)); v=imclose(u,strel('disk',2,0)); f=o.mask;
 assert(isequal(f,bwareaopen(v,20,8)))
 cc=bwconncomp(g,8); hits=sum(cellfun(@(x)any(f(x)),cc.PixelIdxList));
 x=false(size(g)); x(:,1:512)=true;
 A=[size(a),mid,white,alpha,left,nnz(g&~roi),nnz(g&x),nnz(g),cc.NumObjects,hits,nnz(b&g),nnz(u&g),nnz(v&g),nnz(f&g),nnz(b&~g),nnz(u&~g),nnz(v&~g),nnz(f&~g),nnz(f&~g&x),nnz(f&~g&~roi),max([0;o.score(g)]),max(o.score(:))];
 T=[T;[table(id),array2table(A,'VariableNames',split("H W mid white alpha left lost gx gt regions hits raw open close tp rawfp openfp closefp fp leftfp outside peakgt peak")')]];
 end
 writetable(T,"audit/"+m+".csv"); disp(sum(T{:,7:21}))
end
end
