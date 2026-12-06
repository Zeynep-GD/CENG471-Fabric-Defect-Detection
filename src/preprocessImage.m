function I = preprocessImage(raw, cfg)
%PREPROCESSIMAGE Convert grayscale or RGB input to normalized double grayscale.

validateattributes(raw, {'logical','uint8','uint16','single','double'}, ...
    {'nonempty','real','nonsparse','finite'}, mfilename, 'raw');
if ~ismatrix(raw) && ~(ndims(raw) == 3 && size(raw, 3) == 3)
    error('preprocessImage:InvalidShape', 'raw must be H-by-W grayscale or H-by-W-by-3 RGB.');
end
if isfloat(raw) && any(raw(:) < 0 | raw(:) > 1)
    error('preprocessImage:InvalidRange', 'Floating-point image values must be in [0, 1].');
end

% Scale integer input first so grayscale conversion does not round to integers.
I = im2double(raw);
if ndims(I) == 3
    I = rgb2gray(I);
end

useGaussian = cfg.preprocessing.useGaussian;
validateattributes(useGaussian, {'logical'}, {'scalar'}, mfilename, 'useGaussian');
if useGaussian
    sigma = cfg.preprocessing.gaussianSigmaPx;
    validateattributes(sigma, {'numeric'}, {'scalar','real','finite','positive'}, mfilename, 'gaussianSigmaPx');
    I = imgaussfilt(I, double(sigma), 'Padding', 'replicate', 'FilterDomain', 'spatial');
end
% Keep the output in range if floating-point arithmetic crosses an endpoint.
I = min(max(I, 0), 1);
end
