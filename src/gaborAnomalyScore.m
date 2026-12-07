function score = gaborAnomalyScore(features, texture, aggregation)
%GABORANOMALYSCORE Combine deviations from calibrated magnitude statistics.

aggregation = string(aggregation);
if ~isscalar(aggregation) || ~any(aggregation == ["rms","max","mean"])
    error('detectGabor:InvalidAggregation', 'scoreAggregation must be rms, max or mean.');
end
scale = max(double(texture.std),1e-6);
channelCount = size(features,3);
score = zeros(size(features,1),size(features,2));
for k = 1:channelCount
    deviation = abs(features(:,:,k)-double(texture.mean(k))) / scale(k);
    switch aggregation
        case "rms"
            score = score + deviation.^2;
        case "max"
            score = max(score,deviation);
        case "mean"
            score = score + deviation;
    end
end
if aggregation == "rms"
    score = sqrt(score/channelCount);
elseif aggregation == "mean"
    score = score/channelCount;
end
if any(~isfinite(score(:)))
    error('detectGabor:NonfiniteScore', 'The reference statistics produce a nonfinite anomaly score.');
end
end
