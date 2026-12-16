function score = selectedScore(feature,method,model)
if method == "baseline"
    score = feature;
    return
end
if method == "gabor"
    values = feature;
else
    values = feature.values;
end
z = abs(values-reshape(model.center,1,1,[]))./reshape(model.scale,1,1,[]);
if method == "gabor"
    score = sqrt(mean(z.^2,3));
    return
end
% Maximum over features, then over all complete windows covering each pixel.
peaks = max(z,[],3);
score = zeros(feature.size,'single');
for x = 1:numel(feature.starts.colStarts)
    cols = feature.starts.colStarts(x)+(0:11);
    for y = 1:numel(feature.starts.rowStarts)
        rows = feature.starts.rowStarts(y)+(0:11);
        score(rows,cols) = max(score(rows,cols),peaks(y,x));
    end
end
end
