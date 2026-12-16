function mask = selectedMask(score,threshold,method,cfg)
if method == "baseline"
    mask = postprocessMask(score > threshold,cfg);
else
    mask = bwareaopen(score > threshold,6,8);
end
end
