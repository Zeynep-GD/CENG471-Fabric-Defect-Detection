function varargout = fourierWeaveModel(action, varargin)
%FOURIERWEAVEMODEL Classical 2D Fourier periodic weave learning and suppression.
% Implements conjugate-symmetric Gaussian notch filtering learned strictly
% from normal calibration images per fabric type.
%
% Usage:
%   model = fourierWeaveModel('fit', normalImages, normalROIs, fCfg)
%   [residual, periodic, diag] = fourierWeaveModel('apply', I, roi, model, fCfg)
%   H = fourierWeaveModel('mask', Hpad, Wpad, model, fCfg)
%
% Key design choices:
%   1. Peaks are stored in normalized spatial frequency (cycles/pixel in
%      [-0.5, 0.5)) so the same fabric model maps identically to any ROI
%      width, including the 3796-pixel-wide AFID scan.
%   2. Mirror/symmetric padding ('symmetric') prevents FFT wrap-around edge
%      discontinuities without attenuating pixels near real fabric borders.
%   3. Every peak (fy, fx) and its conjugate (-fy, -fx) receive identical
%      smooth Gaussian notch attenuation, guaranteeing real ifft2 output.

switch string(action)
    case "fit"
        [varargout{1:nargout}] = fitWeaveModel(varargin{:});
    case "apply"
        [varargout{1:nargout}] = applyWeaveSuppression(varargin{:});
    case "mask"
        [varargout{1:nargout}] = buildNotchMask(varargin{:});
    otherwise
        error('fourierWeaveModel:UnknownAction', 'Unsupported action: %s', string(action));
end
end

function model = fitWeaveModel(normalImages, normalROIs, fCfg)
%FITWEAVEMODEL Estimate averaged 2D power spectrum and dominant weave peaks.

nImg = numel(normalImages);
assert(nImg >= 1 && nImg == numel(normalROIs), ...
    'fourierWeaveModel:InvalidInput', 'Provide matching non-empty cell arrays of images and ROIs.');

tileSz = double(fCfg.tileSizePx);
psdSum = zeros(tileSz, tileSz);
tileCount = 0;

for j = 1:nImg
    I = double(normalImages{j});
    roi = logical(normalROIs{j});
    cols = find(any(roi, 1));
    if isempty(cols)
        cols = 1:size(I, 2);
    end
    Ic = I(:, cols(1):cols(end));
    [h, w] = size(Ic);

    % Extract non-overlapping tileSz-by-tileSz tiles when possible.
    if h >= tileSz && w >= tileSz
        nRows = floor(h / tileSz);
        nCols = floor(w / tileSz);
        for r = 1:nRows
            rIdx = (r - 1) * tileSz + (1:tileSz);
            for c = 1:nCols
                cIdx = (c - 1) * tileSz + (1:tileSz);
                patch = Ic(rIdx, cIdx);
                patch = patch - mean(patch(:));
                F = fftshift(fft2(patch));
                psdSum = psdSum + abs(F).^2;
                tileCount = tileCount + 1;
            end
        end
    else
        % Fallback for small synthetic test matrices: resize/pad to tileSz.
        patch = Ic - mean(Ic(:));
        F = fftshift(fft2(patch, tileSz, tileSz));
        psdSum = psdSum + abs(F).^2;
        tileCount = tileCount + 1;
    end
end

avgPSD = psdSum / max(tileCount, 1);

% Build normalized frequency grid in [-0.5, 0.5) cycles/pixel.
fyVec = ((0:tileSz - 1) - floor(tileSz / 2)) / tileSz;
fxVec = ((0:tileSz - 1) - floor(tileSz / 2)) / tileSz;
[FX, FY] = meshgrid(fxVec, fyVec);
rad = hypot(FY, FX);

% Exclude DC / low-frequency illumination band when searching weave peaks.
searchPSD = avgPSD;
searchPSD(rad < double(fCfg.dcExcludeFreq)) = 0;

% Search upper half-plane only; conjugate pairs are added automatically.
halfPlane = (FY > 0) | (FY == 0 & FX > 0);
searchPSD(~halfPlane) = 0;

totalHighFreqEnergy = sum(avgPSD(rad >= double(fCfg.dcExcludeFreq)));
maxPeaks = double(fCfg.numPeaks);
minSep = double(fCfg.minPeakSeparationFreq);

peaksFy = zeros(0, 1);
peaksFx = zeros(0, 1);
peakEnergyFrac = zeros(0, 1);

workPSD = searchPSD;
for p = 1:maxPeaks
    [peakVal, linIdx] = max(workPSD(:));
    if peakVal <= 0 || ~isfinite(peakVal)
        break;
    end
    [rPeak, cPeak] = ind2sub(size(workPSD), linIdx);
    fy = FY(rPeak, cPeak);
    fx = FX(rPeak, cPeak);

    % Measure energy fraction inside a 1-sigma radius around both conjugate peaks.
    d1 = hypot(FY - fy, FX - fx);
    d2 = hypot(FY + fy, FX + fx);
    inPeak = (d1 <= double(fCfg.notchSigmaFreq)) | (d2 <= double(fCfg.notchSigmaFreq));
    frac = sum(avgPSD(inPeak)) / max(totalHighFreqEnergy, eps);

    peaksFy(end + 1, 1) = fy; %#ok<AGROW>
    peaksFx(end + 1, 1) = fx; %#ok<AGROW>
    peakEnergyFrac(end + 1, 1) = frac; %#ok<AGROW>

    % Non-maximum suppression around the selected peak before finding next.
    workPSD(d1 < minSep) = 0;
end

% Measure total normal high-frequency energy attenuated by the learned mask.
Htile = buildNotchMask(tileSz, tileSz, struct('peaksFy', peaksFy, 'peaksFx', peaksFx), fCfg);
suppressedEnergyFrac = 1 - sum(avgPSD(rad >= double(fCfg.dcExcludeFreq)) .* ...
    (Htile(rad >= double(fCfg.dcExcludeFreq)).^2)) / max(totalHighFreqEnergy, eps);

model = struct();
model.tileSizePx = tileSz;
model.tileCount = tileCount;
model.avgPSD = avgPSD;
model.fyVec = fyVec;
model.fxVec = fxVec;
model.peaksFy = peaksFy;
model.peaksFx = peaksFx;
model.peakEnergyFrac = peakEnergyFrac;
model.suppressedEnergyFrac = suppressedEnergyFrac;
model.dominantWavelengthPx = zeros(numel(peaksFy), 1);
for p = 1:numel(peaksFy)
    fMag = hypot(peaksFy(p), peaksFx(p));
    if fMag > 0
        model.dominantWavelengthPx(p) = 1 / fMag;
    end
end
end

function H = buildNotchMask(heightPx, widthPx, model, fCfg)
%BUILDNOTCHMASK Build a conjugate-symmetric smooth Gaussian notch mask.
% Strictly enforces H(fy, fx) == H(-fy, -fx) on the discrete fftshift grid
% so that real spatial inputs reconstruct to real spatial outputs.

fyVec = ((0:heightPx - 1) - floor(heightPx / 2)) / heightPx;
fxVec = ((0:widthPx - 1) - floor(widthPx / 2)) / widthPx;
[FX, FY] = meshgrid(fxVec, fyVec);

H = ones(heightPx, widthPx);
sigmaF = max(double(fCfg.notchSigmaFreq), 1e-4);
depth = min(max(double(fCfg.notchDepth), 0), 1);

for p = 1:numel(model.peaksFy)
    fy0 = model.peaksFy(p);
    fx0 = model.peaksFx(p);
    % Circular wrap-around distance on [-0.5, 0.5) handles Nyquist safely.
    dy1 = wrapFreqDiff(FY - fy0);
    dx1 = wrapFreqDiff(FX - fx0);
    dy2 = wrapFreqDiff(FY + fy0);
    dx2 = wrapFreqDiff(FX + fx0);

    g1 = exp(-0.5 * (dy1.^2 + dx1.^2) / (sigmaF^2));
    g2 = exp(-0.5 * (dy2.^2 + dx2.^2) / (sigmaF^2));
    notch = 1 - depth * max(g1, g2);
    H = H .* notch;
end

% Explicit DC and optional slow-illumination handling.
if isfield(fCfg, 'suppressDC') && fCfg.suppressDC
    if isfield(fCfg, 'lowFreqStopSigma') && fCfg.lowFreqStopSigma > 0
        sigmaDC = double(fCfg.lowFreqStopSigma);
        H = H .* (1 - exp(-0.5 * (FY.^2 + FX.^2) / (sigmaDC^2)));
    else
        cy = floor(heightPx / 2) + 1;
        cx = floor(widthPx / 2) + 1;
        H(cy, cx) = 0;
    end
end

% Enforce exact discrete conjugate symmetry in the unshifted FFT domain:
% F_unshifted(mod(-u,M)+1, mod(-v,N)+1) == conj(F_unshifted(u+1, v+1)).
Hu = ifftshift(H);
uMirror = mod(-(0:heightPx - 1), heightPx) + 1;
vMirror = mod(-(0:widthPx - 1), widthPx) + 1;
HuSym = 0.5 * (Hu + Hu(uMirror, vMirror));
H = fftshift(HuSym);
end

function d = wrapFreqDiff(delta)
%WRAPFREQDIFF Wrap normalized frequency differences onto [-0.5, 0.5).
d = mod(delta + 0.5, 1.0) - 0.5;
end

function [residualFull, periodicFull, diag] = applyWeaveSuppression(I, roi, model, fCfg)
%APPLYWEAVESUPPRESSION Suppress learned periodic weave frequencies inside ROI.

I = double(I);
roi = logical(roi);
[Himg, Wimg] = size(I);

cols = find(any(roi, 1));
if isempty(cols)
    residualFull = zeros(Himg, Wimg);
    periodicFull = zeros(Himg, Wimg);
    diag = struct('maxImaginaryResidual', 0, 'roiMean', 0, 'paddedSize', [Himg, Wimg], ...
        'colRange', [1, Wimg], 'notchMask', [], 'spectrumBefore', [], 'spectrumAfter', []);
    return;
end

cStart = cols(1);
cEnd = cols(end);
subI = I(:, cStart:cEnd);
subROI = roi(:, cStart:cEnd);

% Subtract mean intensity over valid ROI pixels to center the signal.
roiMean = mean(subI(subROI));
centered = subI - roiMean;
% Replace any isolated non-ROI pixels inside the bounding columns with 0.
centered(~subROI) = 0;

padPx = max(0, round(double(fCfg.padPx)));
if padPx > 0
    padded = mirrorPad2D(centered, padPx);
else
    padded = centered;
end

[Hpad, Wpad] = size(padded);
F = fftshift(fft2(padded));
Hmask = buildNotchMask(Hpad, Wpad, model, fCfg);
Ffilt = F .* Hmask;

recComplex = ifft2(ifftshift(Ffilt));
maxImag = max(abs(imag(recComplex(:))));
recReal = real(recComplex);

% Crop back to exact ROI bounding columns and restore original coordinates.
if padPx > 0
    resCrop = recReal(padPx + 1:padPx + Himg, padPx + 1:padPx + size(subI, 2));
else
    resCrop = recReal;
end

% Periodic component is the difference between centered signal and residual.
% Note: when lowFreqStopSigma > 0, we separate weave-only periodic energy
% using a weave-only mask (suppressDC = false) so illumination drift is not
% mixed into periodic weave amplitude.
weaveCfg = fCfg;
weaveCfg.suppressDC = false;
HweaveOnly = buildNotchMask(Hpad, Wpad, model, weaveCfg);
Fperiodic = F .* (1 - HweaveOnly);
perComplex = ifft2(ifftshift(Fperiodic));
perReal = real(perComplex);
if padPx > 0
    perCrop = perReal(padPx + 1:padPx + Himg, padPx + 1:padPx + size(subI, 2));
else
    perCrop = perReal;
end

residualFull = zeros(Himg, Wimg);
periodicFull = zeros(Himg, Wimg);
residualFull(:, cStart:cEnd) = resCrop;
periodicFull(:, cStart:cEnd) = perCrop;
residualFull(~roi) = 0;
periodicFull(~roi) = 0;

diag = struct();
diag.maxImaginaryResidual = maxImag;
diag.roiMean = roiMean;
diag.paddedSize = [Hpad, Wpad];
diag.colRange = [cStart, cEnd];
diag.notchMask = Hmask;
diag.spectrumBefore = abs(F);
diag.spectrumAfter = abs(Ffilt);
end

function out = mirrorPad2D(A, padPx)
%MIRRORPAD2D Symmetric reflection padding without requiring padarray.
[h, w] = size(A);
rIdx = reflectIndices(h, padPx);
cIdx = reflectIndices(w, padPx);
out = A(rIdx, cIdx);
end

function idx = reflectIndices(n, padPx)
%REFLECTINDICES Construct 1-based symmetric reflection indices for length n.
if n == 1
    idx = ones(1, 1 + 2 * padPx);
    return;
end
period = 2 * n;
raw = (-padPx):(n - 1 + padPx);
m = mod(raw, period);
idx = zeros(size(m));
for k = 1:numel(m)
    if m(k) < n
        idx(k) = m(k) + 1;
    else
        idx(k) = period - m(k);
    end
end
end
