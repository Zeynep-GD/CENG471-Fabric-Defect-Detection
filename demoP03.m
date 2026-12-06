clc;
clear;
close all;

% Add project folders
addpath('config');
addpath('src');

% Load configuration
cfg = defaultConfig();

% Read dataset manifest
opts = detectImportOptions('dataset/manifest.csv');

opts = setvartype(opts, ...
    {'image_id', 'image_path', 'mask_path', ...
    'fabric_type', 'split'}, 'string');

manifest = readtable('dataset/manifest.csv', opts);

% Select a defective development image
idx = find(manifest.split == "dev" & ...
    manifest.is_defective == 1, 1);

% Read original image
raw = imread(manifest.image_path(idx));

% STEP 1: Preprocessing
I = preprocessImage(raw, cfg);

% STEP 2: Baseline defect detection
[rawMask, score] = detectBaseline(I, cfg);

% STEP 3: Morphological postprocessing
mask = postprocessMask(rawMask, cfg);

% Read ground truth for comparison
gt = imread(manifest.mask_path(idx));

% Print information
fprintf('Image ID: %s\n', manifest.image_id(idx));
fprintf('Ground truth pixels: %d\n', nnz(gt));
fprintf('Raw detected pixels: %d\n', nnz(rawMask));
fprintf('Cleaned detected pixels: %d\n', nnz(mask));

% Display processing stages
figure('Name', 'Baseline Defect Detection', ...
    'Position', [100 100 1200 800]);

subplot(3,2,1);
imshow(raw);
title('Original Image');

subplot(3,2,2);
imshow(I);
title('Preprocessed Image');

subplot(3,2,3);
imshow(score, []);
title('Residual Score');

subplot(3,2,4);
imshow(rawMask);
title('Raw Defect Mask');

subplot(3,2,5);
imshow(mask);
title('Cleaned Defect Mask');

subplot(3,2,6);
imshow(gt);
title('Ground Truth');