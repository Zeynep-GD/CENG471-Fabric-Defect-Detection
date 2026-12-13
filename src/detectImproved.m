function [mask, score] = detectImproved(I, cfg, ref)
%DETECTIMPROVED Difference-of-Gaussians spot detector inside the fabric ROI.
% score = |G(sigma1)*I - G(sigma2)*I| is a band-pass response: it removes slow
% illumination changes (large sigma) and pixel noise (small sigma). The
% threshold is a high quantile of the same score on normal fabric of the same
% type (see experiments/calibrateImproved.m).

validateattributes(I, {'double'}, {'2d','nonempty','nonsparse','real','finite','>=',0,'<=',1}, ...
    mfilename, 'I');
if ~isstruct(ref) || ~isscalar(ref) || ~isfield(ref,'improved')
    error('detectImproved:MissingReference', 'Provide one fabric reference with ref.improved.');
end
model = ref.improved;
if ~isequal(model.settings, rmfield(cfg.improved,intersect(fieldnames(cfg.improved),{'quantile','referenceImageIds'})))
    error('detectImproved:IncompatibleSettings', 'Reference and image must use the same improved settings.');
end
if ~isequal(model.preprocessing, cfg.preprocessing)
    error('detectImproved:IncompatiblePreprocessing', 'Reference and image must use the same preprocessing settings.');
end
validateattributes(model.threshold, {'numeric'}, {'scalar','real','finite','nonnegative'}, ...
    mfilename, 'ref.improved.threshold');

[score, roi] = improvedScore(I, cfg);
mask = score > model.threshold & roi;
end
