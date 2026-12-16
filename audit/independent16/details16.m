function details16
init16
clear rows
t=readtable('trace.csv','TextType','string');c=0;
for j=1:height(E)
 row=E(j,:);id=row.image_id;load("maps/"+id+".mat");
 raw=imread(fullfile(root,row.image_path));g=false(size(raw));if row.is_defective,g=imread(fullfile(root,row.mask_path))>0;end
 r=t(j,:);assert(id==r.id);
 if r.tp==0&&r.gt>0 || id=="0070_023_02" || (r.gt==0&&r.pred>0)
  [~,~,~,~,l,w]=lag16(raw,p.roi);z=p.hybridScore;v=p.wideScore;
  f=g;if ~any(g(:)),f=b;end
  for name=["hybrid","joined","long","output"]
   switch name
    case "hybrid",m=z>1&p.roi;
    case "joined",m=p.localSupport;
    case "long",m=l;
    case "output",m=b;
   end
   cc=bwconncomp(m);
   for pix=cc.PixelIdxList
    ix=pix{1};over=nnz(f(ix));if over==0 && name~="output",continue;end
    [y,x]=ind2sub(size(m),ix);c=c+1;rho=corrcoef(x,y);
    rows(c)=struct('id',id,'stage',name,'area',numel(ix),'over',over,'x',min(x),'y',min(y),'dx',max(x)-min(x),'dy',max(y)-min(y),...
     'maxZ',double(max(z(ix))),'avgZ',double(mean(z(ix))),'maxV',double(max(v(ix))),'strong',any(v(ix)>=1.1|(v(ix)>=.9&z(ix)>=1.6)),...
     'share',mean(w(ix)),'rho',rho(1,end));
   end
  end
 end
 if ismember(id,["0093_030_01","0076_030_03","0102_010_03"])
  x=max(1,r.left-135):r.left+135;
  a=repmat(raw(:,x),1,1,3);o=a;
  for i=1:3
   J=o(:,:,i);J(b(:,x))=255*(i==1);J(g(:,x))=255*(i==2);J(:,136)=255*(i~=1);o(:,:,i)=J;
  end
  imwrite([a o],"panels/"+id+"_edge.png")
 end
end
writetable(struct2table(rows),'components.csv')
summary16
end
