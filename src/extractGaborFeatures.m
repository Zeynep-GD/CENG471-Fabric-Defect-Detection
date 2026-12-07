function features = extractGaborFeatures(I, cfg)
%EXTRACTGABORFEATURES Return one magnitude plane per Gabor filter.

validateattributes(I, {'double'}, {'2d','nonempty','nonsparse','real','finite','>=',0,'<=',1}, ...
    mfilename, 'I');
wavelengths = cfg.gabor.wavelengthsPx;
orientations = cfg.gabor.orientationsDeg;
validateattributes(wavelengths, {'numeric'}, {'vector','nonempty','real','finite','>=',2}, ...
    mfilename, 'wavelengthsPx');
validateattributes(orientations, {'numeric'}, {'vector','nonempty','real','finite','>=',0,'<=',360}, ...
    mfilename, 'orientationsDeg');
if numel(unique(wavelengths)) ~= numel(wavelengths) || numel(unique(orientations)) ~= numel(orientations)
    error('extractGaborFeatures:DuplicateFilters', 'Wavelengths and orientations must each be distinct.');
end

bank = gabor(double(wavelengths), double(orientations), ...
    'SpatialFrequencyBandwidth', 1, 'SpatialAspectRatio', 0.5);
% Sort by orientation first, then by wavelength within each orientation.
[~, order] = sortrows([[bank.Orientation]' [bank.Wavelength]']);
% The toolbox returns magnitudes directly and preserves the image size.
features = imgaborfilt(I, bank(order));
end
