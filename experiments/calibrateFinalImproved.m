function refs = calibrateFinalImproved(calibration,root)
% Build the frozen DualStrict reference from eight normals per fabric.
restore = improvedDependencies();
models = fit14(calibration,root);
fabrics = unique(calibration.fabric_type);
refs = repmat(struct('fabricType',"",'dualStrict',struct()),1,numel(fabrics));
for k = 1:numel(fabrics)
    refs(k).fabricType = fabrics(k);
    refs(k).dualStrict = models.("f_" + fabrics(k));
end
end
