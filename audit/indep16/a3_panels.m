function a3_panels
% GT-centred crops for every dev defect: raw | raw+GT(green) | final mask vs GT.
[~,e]=auditSetup(42);C=string(getenv('AUDIT_CACHE'));e=e(e.is_defective==1,:);
code=extractBetween(e.image_id,6,8);[~,o]=sort(code+e.fabric_type);e=e(o,:);
P={};
for j=1:height(e)
 raw=imread(e.image_path(j));g=readGT(e(j,:),size(raw));M=load(fullfile(C,e.image_id(j)+"_masks.mat"));m=M.improved;
 [y,x]=find(g);w=max(128,max(x)-min(x)+60);w=min(w,1000);cx=round(median(x));cy=round(median(y));
 h=min(256,max(128,round(w/2)));if max(y)-min(y)>h-10,h=256;end
 x1=max(1,min(size(raw,2)-w+1,cx-floor(w/2)));y1=max(1,min(size(raw,1)-h+1,cy-floor(h/2)));
 a=raw(y1:y1+h-1,x1:x1+w-1);b=g(y1:y1+h-1,x1:x1+w-1);c=m(y1:y1+h-1,x1:x1+w-1);
 a=im2uint8(imadjust(im2double(a),stretchlim(a,[.002 .998])));
 s=repmat(a,1,1,3);q=bwperim(imdilate(b,true(3)));t=ov(s,q,[0 255 0]);
 u=ov(ov(ov(zeros(size(s),'uint8')+20,b&~c,[40 90 255]),c&~b,[255 50 50]),b&c,[60 220 60]);
 k=min(256/h,300/w);f=@(z)pad(imresize(z,k,'nearest'),256,300);
 tile=[f(s) f(t) f(u)];hit=nnz(b&c)>0|nnz(g&m)>0;
 tile=insertTextLite(tile,e.image_id(j)+" gt="+nnz(g)+" pr="+nnz(m)+" tp="+nnz(g&m));
 P{end+1}=tile;
end
n=numel(P);per=10;
for p=1:ceil(n/per)
 z=P((p-1)*per+1:min(n,p*per));if mod(numel(z),2),z{end+1}=zeros(size(z{1}),'uint8');end
 imwrite(cell2mat(reshape(z,2,[])'),"audit/indep16/defects_"+p+".png")
end
end
function s=ov(s,m,c),for k=1:3,v=s(:,:,k);v(m)=c(k);s(:,:,k)=v;end,end
function z=pad(z,h,w),o=zeros(h,w,3,'uint8')+60;o(1:min(h,size(z,1)),1:min(w,size(z,2)),:)=z(1:min(h,end),1:min(w,end),:);z=o;end
function t=insertTextLite(t,s)
persistent f ax
if isempty(f)||~isvalid(f),f=figure('Visible','off','Position',[0 0 900 26],'Color','k');ax=axes(f,'Position',[0 0 1 1],'Color','k','XLim',[0 1],'YLim',[0 1]);axis(ax,'off');end
cla(ax);text(ax,.005,.5,s,'Color','w','FontSize',13,'Interpreter','none');q=frame2im(getframe(f));q=imresize(q,[26 size(t,2)]);t=[q;t;zeros(4,size(t,2),3,'uint8')];
end
