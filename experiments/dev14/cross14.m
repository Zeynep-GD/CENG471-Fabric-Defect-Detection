function cross14
[c,e]=loadDevSplitStep1(pwd);out="results/metrics/dev14/";T=table;E=readtable(out+"guard.csv","TextType","string");
for j=1:height(e)
 id=e.image_id(j);a=load(out+"seed42/"+id+".mat");load(out+id+"_raw.mat","first","last","W")
 roi=false(size(a.roi));roi(:,first:last)=true;
 p=E.peak(ismember(E.id,c.image_id(c.fabric_type==e.fabric_type(j))));
 v=zeros(size(roi),'single');v(:,first:last)=W/max(p);
 h=a.h&roi;z=a.z;z(~roi)=0;
 % High local peak requires stronger support to reduce the halo around bright yarn.
 r=h & z>=.5*imdilate(z,true(17));
 r=bwareaopen(r,6);
 pilot=bwareaopen(imreconstruct(v>1,v>.65),12);
 both=r|bwareaopen(imreconstruct(v>1,v>.8),12);
 tight=bwareaopen(h & z>=.60*imdilate(z,true(17)),6);
 alt=tight|bwareaopen(imreconstruct(v>.95,v>.8),12);
 g=false(size(roi));if e.is_defective(j),g=imread(e.mask_path(j))>0;end
 names=["edge","pilotROI","shrink","union","alt"];
 masks={h,pilot,r,both,alt};
 for i=1:numel(names),T=[T;measure14(id,names(i),masks{i},g,roi,a.band)];end
end
writetable(T,out+"cross.csv");summ14(T);
end
