function [mask, score] = detectGLCM(I, cfg, ref)
%DETECTGLCM Threshold local texture deviations from one fabric reference.

required = {'mean','std','featureNames','windowSizePx','stridePx','numGrayLevels', ...
    'offsetsPx','referenceImageIds','referenceImageCount','windowCount','preprocessing'};
if ~isstruct(ref) || ~isscalar(ref) || ~all(isfield(ref, {'fabricType','glcm'})) || ...
        ~isstruct(ref.glcm) || ~isscalar(ref.glcm) || ~all(isfield(ref.glcm, required))
    error('detectGLCM:MissingReference', 'Provide one fabric reference with all required ref.glcm fields.');
end
texture = ref.glcm;
expectedPolicy = "full-image";
if isfield(cfg, 'general') && isfield(cfg.general, 'useFabricROI')
    validateattributes(cfg.general.useFabricROI, {'logical'}, {'scalar'}, mfilename, 'useFabricROI');
    if cfg.general.useFabricROI
        expectedPolicy = "edge-plateau-v1";
    end
end
roiPolicy = "full-image";
if isfield(texture, 'roiPolicy')
    roiPolicy = texture.roiPolicy;
    if ischar(roiPolicy) && isrow(roiPolicy)
        roiPolicy = string(roiPolicy);
    end
end
if ~isequal(roiPolicy, expectedPolicy)
    error('detectGLCM:IncompatibleReference', 'Reference calibration and detector ROI policies must match.');
end
featureNames = ["contrast","correlation","energy","homogeneity"];
if ~isequal(string(texture.featureNames), featureNames) || ...
        ~isequal(texture.windowSizePx, cfg.glcm.windowSizePx) || ...
        ~isequal(texture.stridePx, cfg.glcm.stridePx) || ...
        ~isequal(texture.numGrayLevels, cfg.glcm.numGrayLevels) || ...
        ~isequal(texture.offsetsPx, cfg.glcm.offsetsPx) || ...
        ~isequal(texture.preprocessing, cfg.preprocessing)
    error('detectGLCM:IncompatibleReference', ...
        'Reference feature order, window settings, gray levels, offsets and preprocessing must match.');
end
attributes = {'size',[1 4],'real','finite'};
validateattributes(texture.mean, {'numeric'}, attributes, mfilename, 'ref.glcm.mean');
validateattributes(texture.std, {'numeric'}, [attributes, {'nonnegative'}], mfilename, 'ref.glcm.std');
threshold = cfg.glcm.scoreThreshold;
validateattributes(threshold, {'numeric'}, {'scalar','real','finite','nonnegative'}, mfilename, 'scoreThreshold');

[features, starts] = extractGLCMFeatures(I, cfg);
% A standard deviation floor permits scoring even when a reference feature is constant.
center = reshape(double(texture.mean), 1, 1, 4);
scale = reshape(max(double(texture.std), 1e-6), 1, 1, 4);
Z = abs(features - center) ./ scale;
windowScores = sqrt(mean(Z .^ 2, 3));
if any(~isfinite(windowScores(:)))
    error('detectGLCM:NonfiniteScore', 'The reference statistics produce a nonfinite anomaly score.');
end

% Paint each window's score onto its pixels, keeping the maximum in overlaps.
% Window edges can look blocky (default stride 8). Defects smaller than the
% default 32 px window can be diluted by surrounding normal texture.
% Pixels between windows start at zero if a custom stride exceeds the window size.
w = double(cfg.glcm.windowSizePx);
score = zeros(size(I));
% With the ROI on, a window crossing its border would copy edge texture inside.
inside = true(numel(starts.rowStarts), numel(starts.colStarts));
if expectedPolicy ~= "full-image"
    excluded = integralImage(double(~detectFabricROI(I, cfg)));
    r = starts.rowStarts; k = starts.colStarts;
    inside = excluded(r + w, k + w) - excluded(r, k + w) - excluded(r + w, k) + excluded(r, k) == 0;
end
for c = 1:numel(starts.colStarts)
    cols = starts.colStarts(c) + (0:w - 1);
    for r = 1:numel(starts.rowStarts)
        rows = starts.rowStarts(r) + (0:w - 1);
        if inside(r, c)
            score(rows, cols) = max(score(rows, cols), windowScores(r, c));
        end
    end
end
% Threshold the raw score. The shared pipeline handles mask cleanup.
mask = score > threshold;
end
