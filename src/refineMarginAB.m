function mask = refineMarginAB(raw,parts)
% Refine the local branch only. Intensities are in original 8-bit units.
image = single(raw);
local = parts.local;
left = find(parts.roi(1,:),1);
right = find(parts.roi(1,:),1,'last');
if ~any(local(:)) && ~any(parts.ribbon(:))
    smooth = imgaussfilt(image,1.25,'Padding','symmetric');
    z = parts.hybridScore;
    z(~parts.roi) = 0;
    candidates = bwconncomp(bwareaopen(z>1,6,8) | parts.localSupport,8);
    best = 0;
    winner = [];
    for component = candidates.PixelIdxList
        pixels = component{1};
        [y,x] = ind2sub(size(image),pixels);
        peak = max(z(pixels));
        if numel(pixels)>45 || min(x)<left+12 || max(x)>right-12 || ...
                rangeSpan(x)>20 || rangeSpan(y)>20 || peak<1.3
            continue
        end
        [bg,scale] = surround(smooth,y,x,left,right);
        [mu,noise] = surround(image,y,x,left,right);
        darkness = (mu-mean(image(pixels)))/noise;
        contrast = (bg-mean(smooth(pixels)))/scale;
        if darkness>=.8 && contrast>=1.5 && darkness*peak>best
            best = darkness*peak;
            winner = pixels;
        end
    end
    % Check the margin after ranking, without falling back to another spot.
    [y,~] = ind2sub(size(image),winner);
    if all(y>4 & y<=size(image,1)-4)
        local(winner) = true;
    end
end

smooth = imgaussfilt(image,1,'Padding','symmetric');
mask = local;
components = bwconncomp(local,8);
for component = components.PixelIdxList
    pixels = component{1};
    [y,x] = ind2sub(size(image),pixels);
    if numel(pixels)>80 || rangeSpan(x)>21 || rangeSpan(y)>21
        continue
    end
    [bg,scale] = surround(smooth,y,x,left,right);
    if mean(smooth(pixels))>=bg, continue; end
    peak = max(bg-smooth(pixels));
    if peak<3*scale, continue; end
    rows = max(1,min(y)-4):min(size(image,1),max(y)+4);
    cols = max(left,min(x)-4):min(right,max(x)+4);
    support = bg-smooth(rows,cols)>=max(.65*peak,2*scale);
    anchor = false(size(local));
    anchor(pixels) = true;
    refined = imreconstruct(support & anchor(rows,cols),support,8);
    if nnz(refined)>=4 && nnz(refined)<=3*numel(pixels)
        mask(pixels) = false;
        mask(rows,cols) = mask(rows,cols) | refined;
    end
end
mask = mask | parts.ribbon;
end

function span = rangeSpan(values)
span = max(values)-min(values);
end

function [background,scale] = surround(image,y,x,left,right)
rows = max(1,min(y)-12):min(size(image,1),max(y)+12);
cols = max(left,min(x)-12):min(right,max(x)+12);
ring = image(rows,cols);
ring = ring(rows'<min(y)-3 | rows'>max(y)+3 | cols<min(x)-3 | cols>max(x)+3);
background = median(ring);
scale = max(2,1.4826*median(abs(ring-background)));
end
