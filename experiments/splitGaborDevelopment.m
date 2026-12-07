function [calibration, evaluation] = splitGaborDevelopment(manifest, seed)
%SPLITGABORDEVELOPMENT Keep eight normal images per fabric for calibration.

development = sortrows(manifest(manifest.split == "dev",:),'image_id');
fabrics = unique(development.fabric_type);
assert(~isempty(fabrics),'splitGaborDevelopment:NoDevelopment','No development rows are available.');
originalRng = rng;
restoreRng = onCleanup(@() rng(originalRng));
rng(seed,'twister');
calibrationRows = false(height(development),1);
for k = 1:numel(fabrics)
    normal = find(development.fabric_type == fabrics(k) & development.is_defective == 0);
    if numel(normal) ~= 12
        error('splitGaborDevelopment:NormalCount','Fabric %s must have 12 normal dev rows.',fabrics(k));
    end
    order = randperm(numel(normal));
    calibrationRows(normal(order(1:8))) = true;
end
calibration = development(calibrationRows,:);
evaluation = development(~calibrationRows,:);
end
