function scan14
[c,e]=loadDevSplitStep1(pwd);out="results/metrics/dev14/";T=table;load(out+"lags.mat","L")
for fab=unique(c.fabric_type)'
 ids=c.image_id(c.fabric_type==fab);v=median(L.V(ismember(L.id,ids),:));k=find(islocalmin(v)&(1:14)>=4,1);
 if isempty(k)||v(k)/max(v(1:k))>=.5,continue;end
 P=[];
 for id=ids'
 load(out+id+"_p"+k+".mat","peak");P=[P;reshape(peak,1,3)];
 end
 disp(fab);disp(max(P))
 for j=find(e.fabric_type==fab)'
 id=e.image_id(j);a=load(out+"seed42/"+id+".mat");load(out+id+"_raw.mat","first","last");load(out+id+"_p"+k+".mat","S")
 g=false(size(a.roi));if e.is_defective(j),g=imread(e.mask_path(j))>0;end
 for b=1:3
 for t=[.85 1]
 m=false(size(g));m(:,first:last)=long14(S(:,:,b),max(P(:,b))*t);
 T=[T;measure14(id,"lag"+b+"_"+t,m,g,a.roi,a.band)];
 end
 end
 end
end
writetable(T,out+"scan.csv");summ14(T);
end
