function [feature,I,roi] = selectedFeatures(raw,method,cfg)
% Compute only the selected feature on retained columns, before thresholding.
[I,~,roi] = features14(raw);
crop = I(:,roi(1,:));
switch method
    case "baseline"
        background = imboxfilt(crop,31,'Padding','replicate');
        feature = single(abs(crop-background));
    case "gabor"
        padded = padarray(crop,[48 48],'symmetric');
        planes = extractGaborFeatures(padded,cfg);
        feature = single(planes(49:end-48,49:end-48,:));
    case "glcm"
        cfg.glcm.windowSizePx = 12;
        cfg.glcm.stridePx = 4;
        % extractGLCMFeatures rejects crops smaller than a complete window.
        [values,starts] = extractGLCMFeatures(crop,cfg);
        feature = struct('values',single(values),'starts',starts,'size',size(crop));
end
end
