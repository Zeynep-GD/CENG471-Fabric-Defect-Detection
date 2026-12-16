function c3_fairtexture
% Are Gabor/GLCM weak by nature or by set-up? Same feature code; only the reference statistics and the
% search are limited to fabric (t2ROI), and the threshold is kappa x median normal maximum (3-fold).
[~,~,d,C]=auditSetup(42);cfg=defaultConfig();k=folds3(d);N=~d.is_defective;n=height(d);
for i=1:n
 raw=imread(d.image_path(i));I=preprocessImage(raw,cfg);gd=t2ROI(im2single(raw));gds{i}=gd;x=find(gd(1,:));
 F=extractGaborFeatures(I,cfg);F=reshape(F(:,x,:),[],size(F,3));gm(i,:)=mean(F);gs(i,:)=mean(F.^2);
 [f,s]=extractGLCMFeatures(I,cfg);w=cfg.glcm.windowSizePx;ok=s.colStarts>=x(1)&s.colStarts+w-1<=x(end);L{i}=f(:,ok,:);sr{i}=s.rowStarts;sc{i}=s.colStarts(ok);
end
PG=nan(n,3);GG=PG;PL=PG;GL=PG;
for i=1:n
 raw=imread(d.image_path(i));I=preprocessImage(raw,cfg);g=readGT(d(i,:),size(raw));F=extractGaborFeatures(I,cfg);w=cfg.glcm.windowSizePx;
 for f=1:3
  q=find(N&k~=f&d.fabric_type==d.fabric_type(i));
  m=mean(gm(q,:));t.mean=m;t.std=sqrt(mean(gs(q,:))-m.^2);s=gaborAnomalyScore(F,t,"rms");s(~gds{i})=0;PG(i,f)=max(s(:));GG(i,f)=max([-inf;s(g)]);
  A=cell2mat(cellfun(@(u)reshape(u,[],4),L(q)','uni',0));z=sqrt(mean(((L{i}-reshape(mean(A),1,1,4))./reshape(std(A),1,1,4)).^2,3));PL(i,f)=max(z(:));
  v=-inf;for r=1:size(z,1),for c=1:size(z,2),if any(g(sr{i}(r)+(0:w-1),sc{i}(c)+(0:w-1)),'all'),v=max(v,z(r,c));end,end,end,GL(i,f)=v;
 end
end
save(fullfile(C,'fairtexture.mat'),'PG','GG','PL','GL');
for a=1:2
 if a==1,P=PG;G=GG;nm='gabor';else,P=PL;G=GL;nm='glcm';end
 fprintf('%s argmax on GT %d/189\n',nm,nnz(P(~N,:)==G(~N,:)));
 for kap=1:.1:2,fa=0;al=0;h=0;for f=1:3,for fab=unique(d.fabric_type)',m=d.fabric_type==fab;c=median(P(m&N&k~=f,f));fa=fa+nnz(P(m&N&k==f,f)>kap*c);al=al+nnz(P(m&~N,f)>kap*c);h=h+nnz(G(m&~N,f)>kap*c);end,end
 fprintf(' k%.1f FA %d/84 alarm %d/189 onGT %d/189\n',kap,fa,al,h);end
end
load(fullfile(C,'sdogpeaks.mat'),'P','G');fprintf('signed DoG 3/12+4/16, all 63\n');
for kap=1:.1:1.6,fa=0;al=0;h=0;for f=1:3,for fab=unique(d.fabric_type)',m=d.fabric_type==fab;c=median(P(m&N&k~=f,2:3,:),1);fa=fa+nnz(any(P(m&N&k==f,2:3,:)./c>kap,[2 3]));al=al+nnz(any(P(m&~N,2:3,:)./c>kap,[2 3]));h=h+nnz(any(G(m&~N,2:3,:)./c>kap,[2 3]));end,end
fprintf(' k%.1f FA %d/84 alarm %d/189 onGT %d/189\n',kap,fa,al,h);end
end
