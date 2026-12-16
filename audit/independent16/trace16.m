init16
load refs42.mat
if ~isfolder('panels'),mkdir('panels');end
clear T V
s=defaultStep3Config;
for j=1:height(E)
 row=E(j,:);id=row.image_id;ref=refs([refs.fabricType]==row.fabric_type).dualStrict;
 path16="maps/"+id+".mat";tries=0;
 while ~isfile(path16) && tries<150,pause(2);tries=tries+1;end
 try,load(path16);catch,pause(2);load(path16);end
 raw=imread(fullfile(root,row.image_path));I=preprocessImage(raw,cfg);
 [roi,info]=detectEdgeConnectedROIv2Step4(I,defaultStep1ROIConfig(),true);
 guard=p.roi;v=p.wideScore;z=p.hybridScore;h=p.step4&guard;
 [core,u,wide]=local14(z,h,v,guard);assert(isequal(u,p.localSupport));
 [k,rate,S,Z,l,w,rib]=lag16(raw,guard);assert(isequal(rib,p.ribbon));
 d=computeStep3Score(ref.spec.cues{2},I,roi,[],s)/ref.hybrid.subThresholds(2);
 F=sqrt(max(0,2*(double(z)*ref.hybrid.threshold).^2-d.^2));
 rawH=z>1&guard; rawW=v>1; recW=imreconstruct(rawW,v>.75);
 seedH=imreconstruct(h & (z>=1.5 | v>=1),h)|bwareaopen(h,60);
 % Partial intervention, only the hybrid support is allowed past edge14.
 [~,pre]=local14(z,p.step4,v,roi);
 localRule=@(q) imreconstruct(q & ((v>=1.1) | (v>=.9 & z>=1.6)),q)|bwareaopen(q,50);
 base=localRule(u);assert(isequal(base,p.local));
 % Ablations and separate alternatives. No labels, IDs or GT-dependent decisions.
 dil=imdilate(base,strel('disk',2,0)) & guard;
 shrink=base & (v>=.9|z>=1.25);
 grow=imreconstruct(base,base | (guard & (v>.65|z>.8)));
 variants={b,base,rib,wide,wide|rib,core|rib,u|rib,localRule(core|wide)|rib,...
 localRule(pre)|rib,p.step4,h,bwareaopen(d>1&guard,20),bwareaopen(F>1&guard,20),...
 bwareaopen(rawH,20),bwareaopen(rawW,12)|rib,dil|rib,shrink|rib,grow|rib,...
 bwareaopen(v>.85,12)|rib,bwareaopen(z>.85&guard,12)|rib};
 names=["dual","local","ribbon","wide","simple","coreRibbon","beforeFinal","union","partialNoGuard","step4","step4Guard","dog","fft","rms","plain","dilate","shrink","grow","lowWide","lowHybrid"];
 g=false(size(b));if row.is_defective,g=imread(fullfile(root,row.mask_path))>0;end
 for t=1:numel(names)
  rr=counts16(id,variants{t},g,guard);rr.method=names(t);V(j,t)=rr;
 end
 r=struct('id',id,'gt',nnz(g),'pred',nnz(b),'tp',nnz(b&g),'left',find(guard(1,:),1)-1,...
  'right',size(g,2)-find(guard(1,:),1,'last'),'stepLeft',info.leftCut,'stepRight',info.rightCut,...
  'lost',nnz(g&~guard),'lost4',nnz(g&~roi),'k',double(k),'ratio',double(rate));
 a=evaluateMetricsStep1(b,b,g,guard,info.transitionBandMask,any(g(:)),.1);
 r.match=a.matchedGtRegions1to1;r.erased=a.gtCompCompletelyErased;
 a=evaluateMetricsStep1(b,b,g,guard,info.transitionBandMask,any(g(:)),.5);
 r.match50=a.matchedGtRegions1to1;
 r.fp48=nnz(b(:,r.left+1:r.left+48)&~g(:,r.left+1:r.left+48));
 r.nearGT=nnz(g(:,r.left+1:r.left+48));
 f=g;if ~any(f(:)),f=b;end
 [y,x]=find(f);[yy,xx]=find(b);
 r.x=min([x;Inf]);r.y=min([y;Inf]);r.x2=max([x;0]);r.y2=max([y;0]);
 r.px=min([xx;Inf]);r.py=min([yy;Inf]);r.px2=max([xx;0]);r.py2=max([yy;0]);
 r.d=peak(d,f);r.fft=peak(F,f);r.z=peak(z,f);r.v=peak(v,f);r.q=peak(S,f);r.asym=peak(Z,f);
 r.rawH=nnz(rawH&f);r.h=nnz(h&f);r.seedH=nnz(seedH&f);r.core=nnz(core&f);
 r.rawW=nnz(rawW&f);r.recW=nnz(recW&f);r.wide=nnz(wide&f);r.u=nnz(u&f);
 r.local=nnz(base&f);r.long=nnz(l&f);r.rib=nnz(rib&f);
 r.maxV=max(v(:));r.maxZ=max(z(guard));r.narrow=nnz(guard);
 zone=imdilate(f,strel('disk',8,0))&~f;
 r.contrast=mean(double(raw(f)))-mean(double(raw(zone)));r.std=std(double(raw(zone)));
 r.z8=peak(z,zone);r.v8=peak(v,zone);
 T(j)=r;
 panel16(id,raw,g,z,v,S,u,b,guard)
 if any(g(:)) && any(b(:)) && r.tp==0,panel16(id+"_fp",raw,false(size(g)),z,v,S,u,b,guard);end
 if mod(j,5)==0||j==height(E)
  disp(j);writetable(struct2table(T),'trace.csv');writetable(struct2table(V(:)),'variants.csv');
 end
end
function a=peak(z,f)
a=double(max([z(f);0]));
end
