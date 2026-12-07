clc;
clear;
close all;

addpath('config');
addpath('src');
addpath('experiments');

cfg = defaultConfig();

% Load existing Gabor references
load('results/calibration/gaborReference.mat');

% Read manifest
opts = detectImportOptions('dataset/manifest.csv');

opts = setvartype(opts, ...
    {'image_id', 'image_path', 'mask_path', ...
     'fabric_type', 'split'}, 'string');

manifest = readtable('dataset/manifest.csv', opts);

% Select a defective development image
idx = find(manifest.split == "dev" & ...
           manifest.is_defective == 1, 1);

raw = imread(manifest.image_path(idx));

fabricType = manifest.fabric_type(idx);

% Find the correct fabric reference
refIdx = find(string({gaborReference.fabricType}) ...
              == fabricType, 1);

assert(~isempty(refIdx), ...
    'Fabric reference not found.');

ref = gaborReference(refIdx);

% Preprocessing
I = preprocessImage(raw, cfg);

% Baseline detection
[baselineRaw, baselineScore] = detectBaseline(I, cfg);
baselineMask = postprocessMask(baselineRaw, cfg);

% Gabor detection
[gaborRaw, gaborScore] = detectGabor(I, cfg, ref);
gaborMask = postprocessMask(gaborRaw, cfg);

% Load ground truth after detection
gt = logical(imread(manifest.mask_path(idx)));

% Area analysis
baselineStats = analyzeDefects(baselineMask);
gaborStats = analyzeDefects(gaborMask);

% Performance metrics
baselineMetrics = evaluateMetrics(baselineMask, gt);
gaborMetrics = evaluateMetrics(gaborMask, gt);

% Display information
fprintf('Image ID: %s\n', manifest.image_id(idx));
fprintf('Fabric type: %s\n', fabricType);
fprintf('Ground truth pixels: %d\n', nnz(gt));

disp('BASELINE AREA ANALYSIS');
disp(baselineStats);

disp('BASELINE METRICS');
disp(baselineMetrics);

disp('GABOR AREA ANALYSIS');
disp(gaborStats);

disp('GABOR METRICS');
disp(gaborMetrics);

% Display comparison
figure('Name', 'Baseline vs Gabor', ...
       'Position', [100 100 1200 800]);

subplot(4,2,1);
imshow(raw);
title('Original Image');

subplot(4,2,2);
imshow(I);
title('Preprocessed Image');

subplot(4,2,3);
imshow(baselineScore, []);
title('Baseline Score');

subplot(4,2,4);
imshow(gaborScore, []);
title('Gabor Score');

subplot(4,2,5);
imshow(baselineRaw);
title('Baseline Raw Mask');

subplot(4,2,6);
imshow(gaborRaw);
title('Gabor Raw Mask');

subplot(4,2,7);
imshow(baselineMask);
title('Baseline Cleaned Mask');

subplot(4,2,8);
imshow(gaborMask);
title('Gabor Cleaned Mask');

figure('Name', 'Ground Truth');
imshow(gt);
title('Ground Truth');