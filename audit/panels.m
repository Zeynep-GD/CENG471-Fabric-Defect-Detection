function panels
addpath src config
cfg=defaultConfig;
e=readtable('audit/eval.csv','TextType','string');assert(all(e.split=="dev"))
ids=["0002_000_02","0013_000_05","0005_002_01","0016_006_02","0002_002_00","0102_010_03"];
for id=ids
 r=e(e.image_id==id,:);a=imread(r.image_path);g=false(size(a));if r.is_defective,g=imread(r.mask_path)>0;end
 [y,x]=find(g);if isempty(x), x=260;y=128;end
 [~,i]=min(abs(x-median(x))); xx=min(size(a,2)-255,max(1,x(i)-128))+(0:255); yy=min(137,max(1,y(i)-60))+(0:119);
 if ~r.is_defective,xx=161:416;end
 cols=[201:456 xx];if id=="0005_002_01",cols(1:256)=337:592;end
 if id=="0002_002_00",cols(1:256)=861:1116;end
 if id=="0102_010_03",cols(1:256)=1041:1296;end
 if id=="0013_000_05",cols(1:256)=129:384;end
 B=[a(yy,cols) uint8(g(yy,cols))*255 a(yy,cols)];
 for m=["baseline","gabor","glcm","improved"]
 z=load("audit/"+m+".mat");ref=[];
 if m~="baseline",ref=z.refs(double(r.fabric_type)+1);end
 detector=m;if m=="improved",detector="improved_legacy";end
 o=runDetection(a,detector,cfg,ref);th=.08;if m=="improved",th=ref.improved.threshold;elseif m~="baseline",th=3;end
 B=[B;uint8(180*o.score(yy,cols)/th) uint8(o.rawMask(yy,cols))*255 uint8(o.mask(yy,cols))*255];
 end
 z=load("audit/p_"+id+".mat");B=[B;a(yy,cols) uint8(g(yy,cols))*255 uint8(z.p(yy,cols))*255];
 B(120:120:end,:)=100;B(:,256:256:end)=110;
 imwrite(B,"audit/"+id+".png")
end
end
