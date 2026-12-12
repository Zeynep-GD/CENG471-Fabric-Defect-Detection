function [score, roi] = improvedScore(I, cfg)
%IMPROVEDSCORE Band-pass response of the fabric columns; zero outside the ROI.

roi = detectFabricROIv2(I, cfg);
% Filter only the kept columns so the fabric edge cannot leak into the result.
cols = find(roi(1,:));
J = I(:,cols);
sigma = cfg.improved.sigmaPx;
response = abs(imgaussfilt(J, sigma(1), 'Padding','symmetric') - ...
    imgaussfilt(J, sigma(2), 'Padding','symmetric'));
score = zeros(size(I));
score(:,cols) = response;
end
