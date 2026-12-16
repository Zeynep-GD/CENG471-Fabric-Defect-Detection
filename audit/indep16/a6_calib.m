function a6_calib
[c,~,~,C]=auditSetup(42);R=load(fullfile(C,'refs42.mat'));
for r=R.ri
 h=r.dualStrict.hybrid;m=r.dualStrict.model;p=[];
 fprintf('%s T=%.3f q=[%s] max=[%s] widePeak=%.2f suppr=%.2f lam=[%s] frac=[%s] TF=%.4f TD=%.4f\n',r.fabricType,h.threshold,sprintf('%.2f ',h.perImageQuantiles),sprintf('%.2f ',h.perImageMax),r.dualStrict.widePeak,m.suppressedEnergyFrac,sprintf('%.1f ',m.dominantWavelengthPx),sprintf('%.2f ',m.peakEnergyFrac),h.subThresholds);
end
% wide peaks per normal, and peak position relative to guard start; Step4 ROI vs guard width
for j=1:height(c)
 [~,roi,gd,w]=features14(imread(c.image_path(j)));[p,i]=max(w(:));[y,x]=ind2sub(size(w),i);q=sort(w(gd),'descend');
 fprintf('%s widePeak %.2f at x=%d y=%d (guard %d roi %d) p99.99 %.2f\n',c.image_id(j),p,x,y,find(gd(1,:),1),find(roi(1,:),1),q(ceil(1e-4*numel(q))));
end
end
