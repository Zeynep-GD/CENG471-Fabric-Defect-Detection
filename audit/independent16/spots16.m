init16
load refs42.mat
clear rows a
% Independent fine-scale signed spot response fitted only on normal scans.
for f=unique(C.fabric_type)'
 t=C(C.fabric_type==f,:);peaks=[];
 for j=1:height(t)
  raw=imread(fullfile(root,t.image_path(j)));[~,~,guard]=features14(raw);
  M=spot(raw,guard);peaks(j)=max(abs(M(:)));
 end
 limits.("f"+f)=[max(peaks),median(peaks)];
end
for j=1:height(E)
 row=E(j,:);id=row.image_id;raw=imread(fullfile(root,row.image_path));
 load("maps/"+id+".mat");
 M=spot(raw,p.roi);L=limits.("f"+row.fabric_type);
 for i=1:2
  R=abs(M)/L(i);w=imreconstruct(R>1,R>.62);
  a{i}=bwareaopen(w & R>=.50*imdilate(R,true(13)),5);
 end
 opts={a{1},a{2},b|a{1},b|a{2},p.ribbon|a{1},p.ribbon|a{2}};
 g=false(size(raw));if row.is_defective,g=imread(fullfile(root,row.mask_path))>0;end
 for i=1:numel(opts)
  r=counts16(id,opts{i},g,p.roi);r.method="spot"+i;r.peak=double(max([abs(M(g));0]));r.maxL=double(L(1));r.medL=double(L(2));rows(j,i)=r;
 end
end
writetable(struct2table(rows(:)),'spots.csv')
function M=spot(raw,guard)
M=zeros(size(raw),'single');x=find(guard(1,:));J=im2single(raw(:,x));
a=imgaussfilt(J,1,'Padding','symmetric')-imgaussfilt(J,4,'Padding','symmetric');
m=median(a(:));M(:,x)=(a-m)/max(.001,1.4826*median(abs(a(:)-m)));
end
