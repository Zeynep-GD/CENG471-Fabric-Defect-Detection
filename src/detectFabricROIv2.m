function roi = detectFabricROIv2(I, cfg)
%DETECTFABRICROIV2 Trim side strips whose texture differs from the image centre.
% Columns are compared in blocks against the central fabric (brightness,
% high-pass contrast, horizontal and vertical differences). From each side the
% trimmed region ends before the first run of normal-looking blocks. A side
% with no unusual block is kept whole. Designed for roll images with a fabric
% edge or background beside the fabric; defects near an edge can be lost.

validateattributes(I, {'double'}, {'2d','nonempty','nonsparse','real','finite','>=',0,'<=',1}, ...
    mfilename, 'I');
s = cfg.improved.roi;
[height, width] = size(I);
b = s.blockWidthPx;
n = floor(width/b);
roi = true(height, width);
if n < 8
    return; % Too narrow to estimate the central fabric.
end

highPass = I - imgaussfilt(I, 8, 'Padding', 'replicate');
F = zeros(n, 4);
for k = 1:n
    cols = (k-1)*b + (1:b);
    P = I(:,cols);
    Q = highPass(:,cols);
    F(k,:) = [mean(P(:)) std(Q(:)) mean(abs(diff(P,1,2)),'all') mean(abs(diff(P,1,1)),'all')];
end

middle = F(round(n*0.3):round(n*0.8), :);
center = median(middle, 1);
% A floor relative to the centre value avoids flagging very regular fabrics.
scale = max(1.4826*median(abs(middle-center), 1), [0.08 0.2 0.2 0.2].*max(center, 1e-3));
unusual = any(abs(F-center)./scale > s.tolerance, 2);

limit = round(s.maxTrimFraction*n);
for side = 1:2
    flags = unusual;
    if side == 2
        flags = flipud(flags);
    end
    k = 1;
    last = 0;
    normalRun = 0;
    while k <= limit && normalRun < s.normalRunBlocks
        if flags(k)
            last = k;
            normalRun = 0;
        else
            normalRun = normalRun + 1;
        end
        k = k + 1;
    end
    if last > 0
        cut = min(width, last*b + s.marginPx);
        if side == 1
            roi(:,1:cut) = false;
        else
            roi(:,width-cut+1:width) = false;
        end
    end
end
end
