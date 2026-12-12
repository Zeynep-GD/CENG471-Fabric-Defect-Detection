function threshold = calibrateThreshold(method,cfg,ref,imagePaths,q)
%CALIBRATETHRESHOLD Pool detector scores from normal development images.
% The caller supplies absolute paths to the normal images for one fabric.

validateattributes(q,{'numeric'},{'scalar','real','>',0,'<',1},mfilename,'q');
imagePaths = string(imagePaths);
useROI = isfield(cfg,'general') && isfield(cfg.general,'useFabricROI') && cfg.general.useFabricROI;
scoresByImage = cell(numel(imagePaths),1);
for j = 1:numel(imagePaths)
    I = preprocessImage(imread(imagePaths(j)),cfg);
    switch method
        case 'baseline'
            [~,score] = detectBaseline(I,cfg);
        case 'gabor'
            [~,score] = detectGabor(I,cfg,ref);
        case 'glcm'
            [~,score] = detectGLCM(I,cfg,ref);
        otherwise
            error('calibrateThreshold:InvalidMethod','Method must be baseline, gabor, or glcm.');
    end
    if useROI
        score = score(detectFabricROI(I,cfg));
    end
    scoresByImage{j} = single(score(:));
end
pooled = vertcat(scoresByImage{:});
clear scoresByImage
assert(~isempty(pooled),'calibrateThreshold:NoScores','No calibration pixels are available.');
pooled = sort(pooled);
threshold = double(pooled(ceil(double(q) * numel(pooled))));
validateattributes(threshold,{'numeric'},{'finite','nonnegative'},mfilename,'threshold');
if strcmp(method,'baseline')
    threshold = min(threshold,1);
end
end
