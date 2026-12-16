function target(seed)
addpath(fullfile(fileparts(pwd),'independent16'))
init16
load("../independent16/refs"+seed+".mat","B")
assert(all(B.split=="dev"))
if seed==42,old="dual";else,old="swap7";end
prior=readtable("../independent16/"+old+".csv",'TextType','string');
for j=1:height(B)
 row=B(j,:);id=row.image_id;raw=imread(fullfile(root,row.image_path));load("c"+seed+"_"+id+".mat",'t')
 [m,names]=predictT(raw,t);
 g=false(size(raw));if row.is_defective,g=imread(fullfile(root,row.mask_path))>0;end
 for h=1:numel(m)
  mask=m{h};r=struct('id',id,'method',names(h),'gt',nnz(g),'tp',nnz(g&mask),'n',nnz(mask),'fp',nnz(mask&~g));
  assert(~any(mask(:,1:t.left-1),'all')&&~any(mask(:,t.right+1:end),'all'))
  if h==1,assert(prior.id(j)==id&&prior.tp(j)==r.tp&&prior.fp(j)==r.fp&&prior.gt(j)==r.gt);end
  rows(j,h)=r;
 end
 if mod(j,20)==0,disp(j);end
end
T=struct2table(rows(:));T.iou=T.tp./(T.gt+T.fp);T.err=(T.n-T.gt)./T.gt;T.err(T.gt==0)=nan;
writetable(T,"cases"+seed+".csv")
for h=1:numel(names)
 a=T(T.method==names(h),:);d=a(a.gt>0,:);e=abs(d.err);
 s=struct('method',names(h),'accuracy',mean((a.gt>0)==(a.n>0)),'recall',mean(d.n>0),'hit',nnz(d.tp),'fa',nnz(a.gt==0&a.n>0),'micro',2*sum(a.tp)/sum(a.gt+a.n),'macro',mean(2*d.tp./(d.gt+d.n)),'i10',nnz(d.iou>=.1),'i50',nnz(d.iou>=.5),'mae',mean(abs(d.n-d.gt)),'mape',mean(e),'area25',nnz(e<=.25),'joint',nnz(e<=.25&d.iou>=.5),'wrong',nnz(d.tp==0&d.n>0),'fp',sum(a.fp),'tp',sum(a.tp));
 results(h)=s;
end
writetable(struct2table(results),"metrics"+seed+".csv")
end
