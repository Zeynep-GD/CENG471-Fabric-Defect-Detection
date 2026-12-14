function diagnose14
[c,e,d]=loadDevSplitStep1(pwd);out="results/metrics/dev14/";T=table;U=table;E=readtable(out+"guard.csv","TextType","string");
for j=1:height(d)
 id=d.image_id(j);load(out+id+"_r.mat","masks","ratio");load(out+id+"_raw.mat","first","last","W")
 I=im2single(imread(d.image_path(j)));g=false(size(I));if d.is_defective(j),g=imread(d.mask_path(j))>0;end
 if ~isempty(masks{1})
 b=false(size(I));b(masks{1})=true;h=b;h(:)=false;h(masks{3})=true;
 cc=bwconncomp(b);
 for a=cc.PixelIdxList
 ix=a{1};[y,x]=ind2sub(size(I),ix);span=max(x)-min(x);
 if span<300,continue;end
 rho=corrcoef(x,y);v=[ratio span max(y)-min(y) numel(y)/span abs(rho(1,2)) mean(h(ix)) mean(g(ix)) min(y) max(y)];
 T=[T;[table(id) array2table(v,'VariableNames',split("ratio span dy thick corr support gt y0 y1")')]];
 end
 end
 if ~ismember(id,e.image_id),continue;end
 a=load(out+"seed42/"+id+".mat");v=zeros(size(I),'single');v(:,first:last)=W/max(E.peak(ismember(E.id,c.image_id(c.fabric_type==d.fabric_type(j)))));
 roi=false(size(I));roi(:,first:last)=true;
 m=load(out+id+"_pred.mat");cc=bwconncomp(m.joined);
 for ix=cc.PixelIdxList
 ii=ix{1};vals=[numel(ii) max(a.z(ii)) mean(a.z(ii)) max(v(ii)) mean(v(ii)) nnz(g(ii)) nnz(g)];U=[U;[table(id) array2table(vals,'VariableNames',split("area peak avg broad avb tp gt")')]];
 end
end
writetable(T,out+"shapes.csv");writetable(U,out+"blobs.csv")
end
