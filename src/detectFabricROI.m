function roi = detectFabricROI(I, ~)
%DETECTFABRICROI Exclude only confident uniform side strips.

validateattributes(I, {'double'}, {'2d','nonempty','nonsparse','real','finite','>=',0,'<=',1}, ...
    mfilename, 'I');
width = size(I,2);
roi = true(size(I));
columnMean = mean(I,1);
columnStd = std(I,0,1);
left = backgroundWidth(I, columnMean, columnStd, 1:width);
right = backgroundWidth(I, columnMean, columnStd, width:-1:1);
% Ambiguous images keep their original field of view.
if left + right <= floor(width/2)
    roi(:,1:left) = false;
    roi(:,width-right+1:width) = false;
end
end

function width = backgroundWidth(I, columnMean, columnStd, indices)
% Follow an almost constant plateau only from the outside edge.
edge = columnMean(indices(1));
uniform = columnStd(indices) <= 0.002 & abs(columnMean(indices)-edge) <= 0.003;
firstChange = find(~uniform,1);
width = 0;
if isempty(firstChange) || firstChange-1 < max(8,ceil(0.02*numel(indices)))
    return;
end
lastContext = min(numel(indices),firstChange+max(24,ceil(0.02*numel(indices)))-1);
fabric = I(:,indices(firstChange:lastContext));
% Keep the transition itself. Require evidence of contrasting fabric beyond the strip.
if std(fabric(:)) >= 0.02 && abs(mean(fabric(:))-edge) >= 0.08
    width = firstChange-1;
end
end
