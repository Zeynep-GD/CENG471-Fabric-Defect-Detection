function combine14(seed)
[c,e,d]=loadDevSplitStep1(pwd);if seed~=42,[c,e]=splitGaborDevelopment(d,seed);end
out="results/metrics/dev14/";T=table;E=readtable(out+"guard.csv","TextType","string");load(out+"lags.mat","L");B=[];P=table;
for f=unique(c.fabric_type)'
 ids=c.image_id(c.fabric_type==f);
 v=median(L.V(ismember(L.id,ids),:));k=find(islocalmin(v)&(1:14)>=4,1);q=1;
 if ~isempty(k),q=v(k)/max(v(1:k));end
 P=[P;table(f,q)];thr=max(E.peak(ismember(E.id,ids)));
 for j=find(e.fabric_type==f)'
 id=e.image_id(j);a=load(out+"seed"+seed+"/"+id+".mat");load(out+id+"_raw.mat","first","last","W")
 roi=false(size(a.roi));roi(:,first:last)=true;
 vmap=zeros(size(roi),'single');vmap(:,first:last)=W/thr;
 [core,joined,wide]=local14(a.z,a.h,vmap,roi);
 load(out+id+"_r.mat","masks");r=false(size(roi));r(masks{1})=true;w=false(size(r));w(masks{3})=true;
 long=false(size(r));cc=bwconncomp(r);
 for l=1:cc.NumObjects
 ix=cc.PixelIdxList{l};[y,x]=ind2sub(size(r),ix);span=max(x)-min(x);
 if span>=2*size(r,1)&&span>4*(max(y)-min(y))
 long(ix)=true;
 end
 end
 stable=long & (q<.30);
 backed=imreconstruct(long&w,long);
 % Control: only restore new, unconnected components from the broad cue.
 names=["core","joined","wide","rmsRibbon","gated","backed","ungated","simple"];
 cand={core,joined,wide,(a.h&roi)|stable,joined|stable,joined|backed,joined|long,wide|stable};
 g=false(size(roi));if e.is_defective(j),g=imread(e.mask_path(j))>0;end
 if seed==42
 save(out+id+"_pred.mat",'stable','core','joined','long','wide','backed','-v6')
 if contains(id,"_010_")
 B=[B;imresize([g long backed],.23,'nearest')];
 end
 end
 for b=1:numel(names)
 T=[T;measure14(id,names(b),cand{b},g,roi,a.band)];
 end
 end
end
writetable(P,out+"periodGate"+seed+".csv");writetable(T,out+"mix"+seed+".csv");A=summ14(T);writetable(A,out+"table"+seed+".csv")
if ~isempty(B),imwrite(B,out+"mask.png");end
end
