function panels14
[~,e]=loadDevSplitStep1(pwd);out="results/metrics/dev14/";B=[];
for id=["0005_002_01","0016_006_02","0025_019_02","0075_010_03","0102_010_03","0094_027_05","0009_000_06"]
 j=find(e.image_id==id);I=imread(e.image_path(j));g=false(size(I));if e.is_defective(j),g=imread(e.mask_path(j))>0;end
 a=load(out+"seed42/"+id+".mat");b=load(out+id+"_choice.mat");p=b.cand{2};
 [y,x]=find(g);if isempty(x),[y,x]=find(p);end
 [~,i]=min(abs(x-median(x)));u=x(i);w=y(i);
 if id=="0005_002_01",u=460;w=125;end
 if id=="0102_010_03",u=1350;w=210;end
 xx=max(1,min(size(I,2)-279,u-140))+(0:279);yy=max(1,min(137,w-60))+(0:119);
 row=I(yy,xx);for m={g,a.h,p}
 row=[row zeros(120,3,'uint8') uint8(m{1}(yy,xx))*255];
 end
 B=[B;row;ones(5,size(row,2),'uint8')*80];
end
imwrite(B,out+"examples.png")
end
