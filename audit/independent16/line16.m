function line16
init16
clear rows parts
for f=unique(C.fabric_type)'
 t=C(C.fabric_type==f,:);peaks=[];
 for j=1:height(t)
  raw=imread(fullfile(root,t.image_path(j)));[~,~,guard]=features14(raw);
  M=vert(raw,guard);peaks(j)=max(M(:));
 end
 limits.("f"+f)=max(peaks);
end
c=0;
for j=1:height(E)
 row=E(j,:);id=row.image_id;raw=imread(fullfile(root,row.image_path));
 load("maps/"+id+".mat")
 M=vert(raw,p.roi);R=M/limits.("f"+row.fabric_type);
 w=imreconstruct(R>1,R>.55);cc=bwconncomp(w);mask=false(size(w));
 for pixels=cc.PixelIdxList
  ix=pixels{1};[y,x]=ind2sub(size(w),ix);
  if max(y)-min(y)>=60 && max(y)-min(y)>3*(max(x)-min(x)),mask(ix)=true;end
 end
 ridge=mask & R==imdilate(R,true(1,17));
 line=imdilate(ridge,true(1,5))&mask;
 simple=bwareaopen(p.wideScore>.85,12)|p.ribbon;
 isolated=@(m) line & ~imreconstruct(mask & imdilate(m,true(9)),mask);
 options={b|line,b|isolated(b),simple|isolated(simple),line};
 g=false(size(b));if row.is_defective,g=imread(fullfile(root,row.mask_path))>0;end
 for i=1:numel(options)
  r=counts16(id,options{i},g,p.roi);r.method="line"+i;rows(j,i)=r;
 end
 if any(line(:)),panel16(id+"_line",raw,g,p.hybridScore,p.wideScore,R,line,options{2},p.roi);end
 cc=bwconncomp(g);
 for q=1:cc.NumObjects
  ix=cc.PixelIdxList{q};[y,x]=ind2sub(size(g),ix);c=c+1;
  parts(c)=struct('id',id,'region',q,'area',numel(ix),'x',min(x),'y',min(y),'w',max(x)-min(x)+1,'h',max(y)-min(y)+1,...
   'lost',nnz(~p.roi(ix)),'z',max(p.hybridScore(ix)),'v',max(p.wideScore(ix)),...
   'step4',nnz(p.step4(ix)),'wide',nnz(p.wideSupport(ix)),'joined',nnz(p.localSupport(ix)),'rib',nnz(p.ribbon(ix)),'tp',nnz(b(ix)));
 end
end
writetable(struct2table(rows(:)),'lines.csv');writetable(struct2table(parts),'regions.csv')
end
function M=vert(raw,guard)
M=zeros(size(raw),'single');x=find(guard(1,:));J=im2single(raw(:,x));
a=imgaussfilt(J,[16 2],'Padding','symmetric')-imgaussfilt(J,[16 12],'Padding','symmetric');
m=median(a(:));M(:,x)=abs(a-m)/max(.001,1.4826*median(abs(a(:)-m)));
end
