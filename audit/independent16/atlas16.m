t=readtable('dual.csv','TextType','string');
ix=find(t.iou<.1);sheet=[];
for i=1:numel(ix)
 im=imread("panels/"+t.id(ix(i))+".png");
 sheet=[sheet;im(:,[1:604 605:1208 1813:end],:)];
 if mod(i,7)==0||i==numel(ix)
  imwrite(imresize(sheet,.72),"cases"+ceil(i/7)+".png");sheet=[];
 end
end
init16
t=readtable('trace.csv','TextType','string');
sheet=[];
for id=["0001_000_01","0005_002_01","0006_000_05","0009_000_06","0062_022_00","0065_022_00","0068_023_02","0069_023_02"]
 row=E(E.image_id==id,:);r=t(t.id==id,:);load("maps/"+id+".mat")
 raw=imread(fullfile(root,row.image_path));g=false(size(raw));if row.is_defective,g=imread(fullfile(root,row.mask_path))>0;end
 J=repmat(raw,1,1,3);
 for i=1:3
  tmp=J(:,:,i);tmp(g)=255*(i==2);tmp(b)=255*(i==1);tmp(:,r.left+(1:3))=255*(i~=1);J(:,:,i)=tmp;
 end
 sheet=[sheet;imresize(J(:,1:1500,:),.65);zeros(3,975,3,'uint8')];
end
imwrite(sheet,'edges16.png')
