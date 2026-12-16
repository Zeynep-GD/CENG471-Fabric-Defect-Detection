function vertical16
init16
for seed=[42 7 19 71 101]
 load("refs"+seed+".mat")
 clear rows
 for f=unique(A.fabric_type)'
  t=A(A.fabric_type==f,:);peaks=[];
  for j=1:height(t)
   raw=imread(fullfile(root,t.image_path(j)));[~,~,guard]=features14(raw);
   M=vert(raw,guard);peaks(j)=max(M(:));
  end
  limits.("f"+f)=[max(peaks),median(peaks)];
 end
 for j=1:height(B)
  row=B(j,:);id=row.image_id;raw=imread(fullfile(root,row.image_path));
  if seed==42
   load("maps/"+id+".mat");guard=p.roi;v=p.wideScore;rib=p.ribbon;
  else
   ref=refs([refs.fabricType]==row.fabric_type);
   [~,~,guard,wide]=features14(raw);v=wide/ref.dualStrict.widePeak;
   [~,~,~,~,~,~,rib]=lag16(raw,guard);
  end
  M=vert(raw,guard);L=limits.("f"+row.fabric_type);
  for i=1:2
   R=M/L(i);w=imreconstruct(R>1,R>.55);
   cc=bwconncomp(w);mask=false(size(w));
   for pixels=cc.PixelIdxList
    ix=pixels{1};[y,x]=ind2sub(size(w),ix);
    if max(y)-min(y)>=60 && max(y)-min(y)>3*(max(x)-min(x)),mask(ix)=true;end
   end
   a{i}=mask;
  end
  low=bwareaopen(v>.85,12)|rib;
  variants={low,low|a{1},low|a{2}};
  if seed==42,variants=[variants {b|a{1},b|a{2},a{1},a{2}}];end
  g=false(size(raw));if row.is_defective,g=imread(fullfile(root,row.mask_path))>0;end
  for i=1:numel(variants)
   r=counts16(id,variants{i},g,guard);r.method="v"+i+"s"+seed;rows(j,i)=r;
  end
 end
 writetable(struct2table(rows(:)),"vert"+seed+".csv")
 disp(seed)
end
end
function M=vert(raw,guard)
M=zeros(size(raw),'single');x=find(guard(1,:));J=im2single(raw(:,x));
a=imgaussfilt(J,[16 2],'Padding','symmetric')-imgaussfilt(J,[16 12],'Padding','symmetric');
m=median(a(:));M(:,x)=abs(a-m)/max(.001,1.4826*median(abs(a(:)-m)));
end
