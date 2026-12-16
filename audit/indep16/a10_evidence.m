function a10_evidence
% Key misses and both normal false alarms: raw crop | z map | v map | final mask (green TP, red FP, blue GT outline)
[~,~,d,C]=auditSetup(42);T=readtable('audit/indep16/a1_permethod.csv','TextType','string');
ids=unique(T.id(T.method=="improved"&T.def==1&T.tp==0));A=[];p={};
ids=[ids;"0006_000_05";"0009_000_06"];
for id=ids'
 r=d(d.image_id==id,:);raw=im2double(imread(r.image_path));g=readGT(r,size(raw));a=load(fullfile(C,id+"_masks.mat"));m=a.improved;
 q=load(fullfile(C,id+"_maps.mat"));if any(g(:)),[y,x]=find(g);else,[y,x]=find(m);end
 cx=round(mean([min(x) max(x)]));w=min(4096,max(160,max(x)-min(x)+60));x0=max(1,min(4096-w+1,round(cx-w/2)));xx=x0:min(4096,x0+w-1);
 I=raw(:,xx);I=(I-quantile(I(:),.005))/(diff(quantile(I(:),[.005 .995]))+eps);I=min(max(I,0),1);
 o=bwperim(imdilate(g(:,xx),ones(5)));R=cat(3,I,I,I);O=R;G=m(:,xx);gg=g(:,xx);
 for c=1:3,l=O(:,:,c);l(G&gg)=c==2;l(G&~gg)=c==1;l(o)=c==3;O(:,:,c)=l;end
 h=@(u)ind2rgb(uint8(255*min(double(u)/1.2,1)),hot(256));S={R,h(q.zz(:,xx)),h(q.vv(:,xx)),O};
 S=cellfun(@(u)imresize(u,[256 256],'nearest'),S,'uni',0);B=cat(2,S{:});
 fprintf('%d %s fab%s gt%d zG%.2f vG%.2f zmax%.2f vmax%.2f x0=%d w=%d\n',numel(p)+1,id,r.fabric_type,nnz(g),mx(q.zz,g),mx(q.vv,g),max(q.zz(:)),max(q.vv(:)),x0,w);B(end-2:end,:,:)=1;p{end+1}=B;
end
for s=1:ceil(numel(p)/5),imwrite(cat(1,p{(s-1)*5+1:min(end,s*5)}),sprintf('audit/indep16/misses_%d.png',s));end
end
function v=mx(u,g),v=max([0;double(u(g))]);end
