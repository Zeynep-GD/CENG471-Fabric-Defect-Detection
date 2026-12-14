function balance14
out="results/metrics/dev14/";[~,~,d]=loadDevSplitStep1(pwd);
E=readtable(out+"guard.csv","TextType","string");A=table;G=table;
for seed=[42 7 19 71 101]
 [c,e]=splitGaborDevelopment(d,seed);T=table;
 for j=1:height(e)
 id=e.image_id(j);a=load(out+"seed"+seed+"/"+id+".mat");load(out+id+"_raw.mat","first","last","W")
 roi=false(size(a.roi));roi(:,first:last)=true;v=zeros(size(roi),'single');
 v(:,first:last)=W/max(E.peak(ismember(E.id,c.image_id(c.fabric_type==e.fabric_type(j)))));
 [~,joined,~]=local14(a.z,a.h,v,roi);
 load(out+id+"_r.mat","masks");r=ridge14(masks,size(roi));
 % Hold amplitude thresholds fixed; lower the area-only bypass from 50 to 30.
 strong=imreconstruct(joined & ((v>=1.1) | (v>=.9 & a.z>=1.6)),joined);
 local=strong|bwareaopen(joined,30);
 b=local|r;g=false(size(roi));if e.is_defective(j),g=imread(e.mask_path(j))>0;end
 T=[T;measure14(id,"balanced",b,g,roi,a.band)];
 if seed==42
 save(out+id+"_balanced.mat","b","local","-v6")
 G=[G;measure14(id,"localOnly",local,g,roi,a.band)];
 % Verify scores independently of the measurement helper.
 assert(T.tp(end)==sum(b(g))&&T.fp(end)==sum(b(~g))&&T.gt(end)==nnz(g))
 end
 end
 writetable(T,out+"balance"+seed+".csv");s=summ14(T);s.seed=seed;A=[A;s];
end
writetable(A,out+"balanced.csv");writetable(G,out+"localOnly.csv");summ14(G);
end
