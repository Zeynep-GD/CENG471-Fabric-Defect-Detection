function [I,roi,guard,wide] = features14(raw)
% Common features for calibration and deployment. Input is one grayscale scan.
I = preprocessImage(raw,defaultConfig());
roi = detectEdgeConnectedROIv2Step4(I,defaultStep1ROIConfig(),true);
J = im2single(raw);
guard = edge14(J,roi);
x = find(guard(1,:));
J = J(:,x);
delta = abs(imgaussfilt(J,3,'Padding','symmetric') - imgaussfilt(J,12,'Padding','symmetric'));
sample = delta(1:4:end,1:4:end);
center = median(sample(:));
scale = max(.001,1.4826*median(abs(sample(:)-center)));
wide = zeros(size(raw),'single');
wide(:,x) = imboxfilt(abs(delta-center)/scale,[5 5],'Padding','symmetric');
end
