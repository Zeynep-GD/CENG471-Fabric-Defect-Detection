function a12_perturb
% Frozen DualStrict with the seed-42 references on perturbed inputs (91 evaluation frames), plus ribbon share.
[~,e,d,C]=auditSetup(42);z=load(fullfile(C,'refs42.mat'));for q=z.ri(:)',R.("f_"+string(q.fabricType))=q.dualStrict;end;T=table;K=table;rng(1)
P={"none",@(x)x;"gain0.9",@(x)x*.9;"gain1.1",@(x)min(x*1.1,1);"noise0.01",@(x)min(max(x+.01*randn(size(x),'single'),0),1);"noise0.02",@(x)min(max(x+.02*randn(size(x),'single'),0),1);"blur0.6",@(x)imgaussfilt(x,.6);"mirrored",@(x)fliplr(x)};
for i=1:height(e),raw=im2single(imread(e.image_path(i)));g=readGT(e(i,:),size(raw));
 for a=1:size(P,1),u=im2uint8(P{a,2}(raw));gg=g;if a==7,gg=fliplr(g);end
  tic;[m,p]=detect14(u,R.("f_"+e.fabric_type(i)));t=toc;T=[T;mrow(e.image_id(i),e.fabric_type(i),e.is_defective(i),P{a,1},m,gg)];
  if a==1&&any(p.ribbon(:)),K=[K;table(e.image_id(i),nnz(g),nnz(m&g),nnz(p.ribbon&g),nnz(p.local&g),nnz(p.ribbon),'VariableNames',{'id','gt','tp','tpRib','tpLocal','rib'})];end
  if a==1,tt(i)=t;end
 end
end
s=summ(T);disp(s(:,{'m','nDef','nNorm','imgTP','imgFP','touch','wrongPlace','iou10','iou50','miF1','maIoU','a25'}));writetable(s,'audit/indep16/a12_perturb.csv');disp(K);fprintf('median time %.2f s\n',median(tt));
end
