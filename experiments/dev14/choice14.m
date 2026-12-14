function choice14(seed)
[c,e,d]=loadDevSplitStep1(pwd);if seed~=42,[c,e]=splitGaborDevelopment(d,seed);end
out="results/metrics/dev14/";T=table;E=readtable(out+"guard.csv","TextType","string");
for j=1:height(e)
 id=e.image_id(j);a=load(out+"seed"+seed+"/"+id+".mat");load(out+id+"_raw.mat","first","last","W")
 roi=false(size(a.roi));roi(:,first:last)=true;
 v=zeros(size(roi),'single');v(:,first:last)=W/max(E.peak(ismember(E.id,c.image_id(c.fabric_type==e.fabric_type(j)))));
 [core,joined,wide]=local14(a.z,a.h,v,roi);
 load(out+id+"_r.mat","masks");r=ridge14(masks,size(roi));
 % For compact targets require agreement or clear evidence on one scale.
 confident=imreconstruct(joined & ((v>=1.1) | (v>=.9 & a.z>=1.6)),joined) | bwareaopen(joined,50);
 clean=imreconstruct(wide & v>=1.1,wide) | bwareaopen(wide,50);
 names=["dual","dualStrict","simple","simpleStrict","rmsPlus"];
 cand={joined|r,confident|r,wide|r,clean|r,(a.h&roi)|r};
 g=false(size(roi));if e.is_defective(j),g=imread(e.mask_path(j))>0;end
 if seed==42,save(out+id+"_choice.mat",'cand','r','-v6');end
 for b=1:numel(names)
 T=[T;measure14(id,names(b),cand{b},g,roi,a.band)];
 end
end
writetable(T,out+"choice"+seed+".csv");summ14(T);
end
