function testDetection()
%TESTDETECTION Check P03 behavior using synthetic inputs only.

repoRoot = fileparts(fileparts(mfilename('fullpath')));
originalPath = path;
restorePath = onCleanup(@() path(originalPath));
addpath(fullfile(repoRoot, 'src'), fullfile(repoRoot, 'config'));
cfg = defaultConfig();

noBlur = cfg;
noBlur.preprocessing.useGaussian = false;
gray = uint8([0 64 255; 255 128 0]);
expected = double(gray) / 255;
assert(isequal(preprocessImage(gray, noBlur), expected));
rgb = cat(3, gray, zeros(size(gray), 'uint8'), zeros(size(gray), 'uint8'));
I = preprocessImage(rgb, noBlur);
assert(isa(I, 'double') && isequal(size(I), size(gray)));
assert(all(isfinite(I(:)) & I(:) >= 0 & I(:) <= 1));
assert(abs(I(2, 1) - 0.2989) < 1e-4); % Pure red contributes about 30% of its intensity.
assert(isequal(preprocessImage(expected, noBlur), expected));
assert(isequal(preprocessImage(single([0.25 0.5]), noBlur), [0.25 0.5]));
assert(isequal(preprocessImage(uint16([0 65535]), noBlur), [0 1]));
assert(isequal(preprocessImage(logical([0 1]), noBlur), [0 1]));
assert(all(abs(preprocessImage(true(2, 4, 3), noBlur) - 1) < 1e-12, 'all'));
assertRejects(@() preprocessImage([], cfg));
assertRejects(@() preprocessImage(int16(10), cfg));
assertRejects(@() preprocessImage(zeros(2, 3, 2), cfg));
assertRejects(@() preprocessImage(complex(0.2, 0.1), cfg));
assertRejects(@() preprocessImage([-0.1 1], cfg));
assertRejects(@() preprocessImage(cat(3, 1.1, 0, 0), cfg));
assertRejects(@() preprocessImage([NaN Inf], cfg));
impulse = zeros(17, 21);
impulse(9, 11) = 1;
blurred = preprocessImage(impulse, cfg);
assert(isequal(size(blurred), size(impulse)));
assert(blurred(9, 11) < 1 && blurred(9, 10) > 0);
assert(all(abs(preprocessImage(ones(5, 9), cfg) - 1) < 1e-12, 'all'));
disp('Preprocessing checks passed.');

for width = [19 43]
    I = 0.6 * ones(33, width);
    [mask, score] = detectBaseline(I, cfg);
    assert(isequal(size(mask), size(I)) && isequal(size(score), size(I)));
    assert(islogical(mask) && ~any(mask(:)) && all(score(:) == 0));
end
I = 0.5 * ones(90, 130);
I(36:40, 36:40) = 0.95;
I(51:55, 91:95) = 0.05;
[mask, score] = detectBaseline(I, cfg);
assert(islogical(mask) && isa(score, 'double'));
assert(isequal(size(mask), size(I)) && isequal(size(score), size(I)));
assert(all(isfinite(score(:)) & score(:) >= 0));
assert(mask(38, 38) && mask(53, 93) && all(score(mask) > cfg.baseline.residualThreshold));
assert(~any(mask([1 end], :), 'all') && ~any(mask(:, [1 end]), 'all'));

% At the upper-left corner, replication repeats the lone bright value four times.
smallWindow = cfg;
smallWindow.baseline.backgroundWindowSizePx = 3;
corner = zeros(4, 6);
corner(1, 1) = 1;
[~, score] = detectBaseline(corner, smallWindow);
assert(abs(score(1, 1) - 5/9) < 1e-12);
smallWindow.baseline.residualThreshold = score(1, 1);
mask = detectBaseline(corner, smallWindow);
assert(~mask(1, 1)); % The comparison is strictly greater than the threshold.
smallWindow.baseline.backgroundWindowSizePx = 4;
assertRejects(@() detectBaseline(corner, smallWindow));
assertRejects(@() detectBaseline(single(corner), cfg));
disp('Baseline checks passed.');

noCleanup = cfg;
noCleanup.postprocessing.openingRadiusPx = 0;
noCleanup.postprocessing.closingRadiusPx = 0;
noCleanup.postprocessing.minRegionAreaPx = 0;
areaOnly = noCleanup;
areaOnly.postprocessing.minRegionAreaPx = 20;
empty = false(25, 40);
assert(isequal(postprocessMask(empty, cfg), empty));
full = true(size(empty));
assert(isequal(postprocessMask(full, cfg), full));
small = empty;
small(3:5, 3:5) = true;
large = empty;
large(11:14, 14:18) = true; % Exactly 20 pixels.
assert(nnz(small) == 9 && isequal(postprocessMask(small, noCleanup), small));
assert(isequal(postprocessMask(small, areaOnly), empty));
assert(isequal(postprocessMask(large, areaOnly), large));
mixed = small | large;
mixed(22, 36) = true;
noCleanup.postprocessing.minRegionAreaPx = 1;
assert(isequal(postprocessMask(mixed, noCleanup), mixed));
cleaned = postprocessMask(mixed, areaOnly);
assert(islogical(cleaned) && isequal(size(cleaned), size(mixed)) && isequal(cleaned, large));

diagonal = empty;
diagonal(3, 3) = true;
diagonal(4, 4) = true;
areaOnly.postprocessing.minRegionAreaPx = 2;
assert(isequal(postprocessMask(diagonal, areaOnly), diagonal)); % Corner contact is connected.
openingOnly = noCleanup;
openingOnly.postprocessing.openingRadiusPx = 1;
opened = postprocessMask(mixed, openingOnly);
assert(~opened(22, 36));
closingOnly = noCleanup;
closingOnly.postprocessing.closingRadiusPx = 1;
withHole = large;
withHole(12, 16) = false;
closed = postprocessMask(withHole, closingOnly);
assert(closed(12, 16));
areaOnly.postprocessing.minRegionAreaPx = -1;
assertRejects(@() postprocessMask(mixed, areaOnly));
assertRejects(@() postprocessMask(double(mixed), cfg));
disp('Morphology checks passed.');
end

function assertRejects(operation)
try
    operation();
catch exception
    assert(~isempty(exception.identifier) && ~isempty(exception.message));
    return;
end
error('testDetection:ExpectedError', 'An invalid input or configuration was accepted.');
end
