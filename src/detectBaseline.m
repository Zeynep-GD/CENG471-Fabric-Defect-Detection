function [mask, score] = detectBaseline(I, cfg)
%DETECTBASELINE Threshold the absolute residual from a square local mean.

validateattributes(I, {'double'}, {'2d','nonempty','real','nonsparse','finite','>=',0,'<=',1}, ...
    mfilename, 'I');
windowSize = cfg.baseline.backgroundWindowSizePx;
threshold = cfg.baseline.residualThreshold;
validateattributes(windowSize, {'numeric'}, {'scalar','real','finite','positive','odd'}, ...
    mfilename, 'backgroundWindowSizePx');
validateattributes(threshold, {'numeric'}, {'scalar','real','finite','>=',0,'<=',1}, ...
    mfilename, 'residualThreshold');

if all(I(:) == I(1))
    % The mean equals the intensity everywhere. Avoid roundoff at zero threshold.
    score = zeros(size(I));
else
    windowSize = double(windowSize);
    kernel = ones(windowSize, windowSize) / windowSize^2;
    % Replicate edge values and keep the input size. The kernel is symmetric.
    background = imfilter(I, kernel, 'replicate', 'same', 'corr');
    score = abs(I - background);
end
mask = score > threshold;
end
