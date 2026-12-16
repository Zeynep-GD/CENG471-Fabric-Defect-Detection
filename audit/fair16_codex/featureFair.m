function [F,time]=featureFair(I,cfg,method,period)
% I is the preprocessed image within the common fabric ROI.
timer=tic;
switch method
 case "baseline"
    background=imboxfilt(I,31,'Padding','replicate');
    residual=abs(I-background);
    spread=sqrt(max(0,imboxfilt(I.^2,31,'Padding','replicate')-background.^2));
    F={single(residual),single(residual./max(.03,spread))};
    time=[toc(timer) toc(timer)];
 case "gabor"
    % Interior filtering with reflected context at both crop boundaries.
    padded=padarray(I,[48 48],'symmetric');
    fixed=extractGaborFeatures(padded,cfg);
    fixed=single(fixed(49:end-48,49:end-48,:));tFixed=toc(timer);
    timer=tic;
    cfg.gabor.wavelengthsPx=period*[.8 1 1.6];
    adapted=extractGaborFeatures(padded,cfg);
    adapted=single(adapted(49:end-48,49:end-48,:));
    F={fixed,adapted};
    time=[tFixed toc(timer)];
 case "glcm"
    % Store each window score grid at the recorded window-center coordinates.
    [base,starts]=extractGLCMFeatures(I,cfg);
    F{1}=pack(base,starts,32,size(I));tFixed=toc(timer);
    timer=tic;
    cfg.glcm.windowSizePx=12;cfg.glcm.stridePx=4;
    [fine,starts]=extractGLCMFeatures(I,cfg);
    F{2}=pack(fine,starts,12,size(I));time=[tFixed toc(timer)];
end
end
function item=pack(v,s,w,sz)
item=struct('values',single(v),'y',s.rowStarts,'x',s.colStarts,'window',w,'size',sz);
end
