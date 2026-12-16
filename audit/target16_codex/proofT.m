function proofT
addpath(fullfile(fileparts(pwd),'independent16'))
init16
sheet=[];
for id=["0032_019_02","0052_019_03","0045_019_04","0024_019_02","0002_000_02"]
 row=E(E.image_id==id,:);raw=imread(fullfile(root,row.image_path));load("c42_"+id+".mat",'t')
 [m,names]=predictT(raw,t);b=m{1};u=m{names=="selective"};v=m{names=="marginAB"};
 g=false(size(raw));if row.is_defective,g=imread(fullfile(root,row.mask_path))>0;end
 focus=g;if ~any(g(:)),focus=u;end
 [y,x]=find(focus);y0=max(25,min(232,round(mean(y))));x0=round(mean(x));
 Y=y0+(-24:23);X=x0+(-32:31);J=repmat(raw(Y,X),1,1,3);tile=J;
 for opt={g,b,u,v}
  a=opt{1};a=a(Y,X);R=J;
  for k=1:3
   K=J(:,:,k);K(a)=255*(k==2);R(:,:,k)=K;
  end
  tile=[tile uint8(zeros(48,1,3)) R];
 end
 sheet=[sheet;tile;uint8(zeros(1,size(tile,2),3))];
end
imwrite(imresize(sheet,3,'nearest'),'proof.png')
end
