function stats = analyzeDefects(mask)
%ANALYZEDEFECTS Measure foreground regions in a logical prediction mask.

validateattributes(mask, {'logical'}, {'2d','nonempty'}, mfilename, 'mask');
mask = full(mask); % The connected-component routine works on a full image.

% Eight-connectivity joins foreground pixels that share an edge or corner.
components = bwconncomp(mask, 8);
stats.count = components.NumObjects;
stats.totalAreaPx = nnz(mask);
stats.areaPercent = 100 * stats.totalAreaPx / numel(mask);
stats.regions = regionprops(components, 'Area', 'BoundingBox');
end
