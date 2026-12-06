function mask = postprocessMask(mask, cfg)
%POSTPROCESSMASK Clean a logical defect mask with independently enabled operations.

validateattributes(mask, {'logical'}, {'2d','nonempty','nonsparse'}, mfilename, 'mask');
openingRadius = cfg.postprocessing.openingRadiusPx;
closingRadius = cfg.postprocessing.closingRadiusPx;
minArea = cfg.postprocessing.minRegionAreaPx;
attributes = {'scalar','real','finite','integer','nonnegative'};
validateattributes(openingRadius, {'numeric'}, attributes, mfilename, 'openingRadiusPx');
validateattributes(closingRadius, {'numeric'}, attributes, mfilename, 'closingRadiusPx');
validateattributes(minArea, {'numeric'}, attributes, mfilename, 'minRegionAreaPx');

% Use exact disk neighborhoods. Opening removes thin parts and isolated pixels.
if openingRadius > 0
    mask = imopen(mask, strel('disk', double(openingRadius), 0));
end
% Closing fills small holes and may link nearby regions.
if closingRadius > 0
    mask = imclose(mask, strel('disk', double(closingRadius), 0));
end
% Regions can connect through corners as well as shared edges.
if minArea > 1
    mask = bwareaopen(mask, double(minArea), 8);
end
end
