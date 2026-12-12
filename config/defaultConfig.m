function cfg = defaultConfig()
%DEFAULTCONFIG Return shared settings for the fabric defect project.
% Algorithm settings are provisional starting values for development data.

% General settings for the single-image workflow.
cfg.general.defaultMethod = 'baseline';

% Preprocessing settings for optional Gaussian smoothing.
cfg.preprocessing.useGaussian = true;
cfg.preprocessing.gaussianSigmaPx = 0.8; % Standard deviation in pixels.

% Baseline settings for local background estimation and residual thresholding.
cfg.baseline.backgroundWindowSizePx = 31; % Side length of the square window in pixels.
cfg.baseline.residualThreshold = 0.08; % Absolute intensity difference on the [0, 1] scale.

% Gabor settings for the filter bank and reference-based anomaly threshold.
cfg.gabor.wavelengthsPx = [4 8 16];
cfg.gabor.orientationsDeg = [0 45 90 135];
cfg.gabor.scoreThreshold = 3; % Unitless reference-normalized score.
cfg.gabor.scoreAggregation = 'rms'; % Original channel combination.
cfg.gabor.useFabricROI = false; % Preserve the original full-image method by default.

% GLCM settings for local texture features and reference-based thresholding.
cfg.glcm.windowSizePx = 32; % Side length of the square window in pixels.
cfg.glcm.stridePx = 8; % Distance between window positions in pixels.
cfg.glcm.numGrayLevels = 16;
cfg.glcm.offsetsPx = [0 1; -1 1; -1 0; -1 -1]; % One [row, column] offset per row, in pixels.
cfg.glcm.scoreThreshold = 3; % Unitless reference-normalized score.

% Improved method: difference of Gaussians inside an adaptive fabric ROI.
cfg.improved.sigmaPx = [2 8]; % Inner and outer Gaussian standard deviations in pixels.
cfg.improved.quantile = 0.9999; % Threshold quantile of normal-fabric scores.
cfg.improved.roi.blockWidthPx = 32;
cfg.improved.roi.tolerance = 5; % Robust deviations from the central fabric.
cfg.improved.roi.normalRunBlocks = 2;
cfg.improved.roi.marginPx = 16;
cfg.improved.roi.maxTrimFraction = 0.3;

% Shared mask cleanup settings for disk-shaped opening and closing.
cfg.postprocessing.openingRadiusPx = 1;
cfg.postprocessing.closingRadiusPx = 2;
cfg.postprocessing.minRegionAreaPx = 20; % Minimum connected region area in square pixels.

% Experiment settings for a reproducible image-level data split.
cfg.experiment.randomSeed = 42;
cfg.experiment.developmentRatio = 0.60;
cfg.experiment.testRatio = 0.40;
end
