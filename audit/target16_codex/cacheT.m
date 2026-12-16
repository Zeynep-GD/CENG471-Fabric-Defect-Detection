function cacheT(seed)
addpath(fullfile(fileparts(pwd),'independent16'))
init16
load("../independent16/refs"+seed+".mat","B","refs")
assert(all(B.split=="dev")&&height(B)==91)
for j=1:height(B)
 row=B(j,:);id=row.image_id;
 raw=imread(fullfile(root,row.image_path));
 [b,p]=detect14(raw,refs([refs.fabricType]==row.fabric_type).dualStrict);
 z=p.hybridScore;z(~p.roi)=0;v=p.wideScore;
 iz=find(z>.65);iv=find(v>.65);
 t=struct('iz',iz,'iv',iv,'z',z(iz),'v',v(iv),'left',find(p.roi(1,:),1),'right',find(p.roi(1,:),1,'last'),'local',find(p.local),'rib',find(p.ribbon),'u',find(p.localSupport));
 save("c"+seed+"_"+id+".mat",'t')
 if mod(j,10)==0,disp(j);end
end
end
