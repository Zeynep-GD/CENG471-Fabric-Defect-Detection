function cfg = defaultConfig()
%DEFAULTCONFIG Return shared settings for the fabric defect project.
% cfg.selected identifies the frozen detector versions.

% General settings for the single-image workflow.
cfg.general.defaultMethod = 'improved';

% Frozen detector selection. Calibrated references must carry the same values.
cfg.selected = struct('baseline',"baseline_cal20",'gabor',"gabor_cal6", ...
    'glcm',"glcm_smallWindow",'improved',"improved_marginAB", ...
    'revision',"R07-B.1",'roi',"Step4+edge14",'sigma',0.8, ...
    'baselineWindow',31,'gaborBank',[4 8 16 0 45 90 135], ...
    'padding',48,'sampleStep',16,'glcmWindowStrideLevels',[12 4 16], ...
    'offsets',[0 1;-1 1;-1 0;-1 -1],'threshold',"max of 8 component peaks, 11 bisections", ...
    'baselineCleanup',[1 2 20 8],'textureCleanup',[0 0 6 8], ...
    'improvedPolicy',"DualStrict calibration, compact local refinement OR ribbon");

% Preprocessing settings for optional Gaussian smoothing.
cfg.preprocessing.useGaussian = true;
cfg.preprocessing.gaussianSigmaPx = 0.8; % Standard deviation in pixels.

% Gabor filter bank.
cfg.gabor.wavelengthsPx = [4 8 16];
cfg.gabor.orientationsDeg = [0 45 90 135];

% GLCM quantization and directions. selectedFeatures sets the 12 px window and 4 px stride.
cfg.glcm.numGrayLevels = 16;
cfg.glcm.offsetsPx = [0 1; -1 1; -1 0; -1 -1]; % One [row, column] offset per row, in pixels.

% Quantile level of the Improved calibration, recorded with the evaluation output.
cfg.improved.quantile = 0.9999;

% Baseline mask cleanup with disk-shaped opening and closing.
cfg.postprocessing.openingRadiusPx = 1;
cfg.postprocessing.closingRadiusPx = 2;
cfg.postprocessing.minRegionAreaPx = 20; % Minimum connected region area in square pixels.

% Experiment settings for a reproducible image-level data split.
cfg.experiment.randomSeed = 42;
cfg.experiment.developmentRatio = 0.60;
cfg.experiment.testRatio = 0.40;
end
