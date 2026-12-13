function strips
addpath src config
e=readtable('audit/eval.csv','TextType','string'); cfg=defaultConfig;
assert(all(e.split=="dev"))
B=[]; C=[];
for id=["0001_000_01","0005_002_01","0002_000_02","0016_006_02","0002_002_00","0013_000_05","0102_010_03"]
 r=e(e.image_id==id,:); a=imread(r.image_path); g=false(size(a));
 if r.is_defective,g=imread(r.mask_path)>0;end
 roi=detectFabricROIv2(preprocessImage(a,cfg),cfg);
 b=repmat(a,1,1,3); k=bwperim(roi,4)&~bwperim(true(size(a))); g=imdilate(bwperim(g),ones(3));
 b(:,:,1)=max(a,255*uint8(k)); b(:,:,2)=max(a,255*uint8(g));b(:,:,3)=a.*uint8(~(k|g));
 B=[B;imresize(b,.32);zeros(6,1311,3,'uint8')];
 C=[C;a(70:149,1:650)];
end
imwrite(B,'audit/strips.png');imwrite(C,'audit/edges.png')
end
