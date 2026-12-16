function gd=t2ROI(I)
% Reuse the audited ROI exactly as production calls it (sigma 0.8 input), then give up 12 more
% columns so the selvedge cannot set statistics.
% History: the first version passed the unsmoothed image; the ROI then failed on fabrics 04/06.
roi=detectEdgeConnectedROIv2Step4(preprocessImage(I,defaultConfig()),defaultStep1ROIConfig(),true);gd=edge14(im2single(I),roi);
a=find(gd(1,:),1);if a>1,gd(:,a:a+11)=false;end
end
