function ppCfg = defaultStep2Config(name, experimentGroup)
%DEFAULTSTEP2CONFIG Return baseline Step 2 postprocessing configuration.
% Matches production postprocessMask.m settings (opening=1, closing=2,
% minArea=20, no hysteresis, no confidence-aware filtering) by default.

if nargin < 1 || isempty(name)
    name = "P0_Original";
end
if nargin < 2 || isempty(experimentGroup)
    experimentGroup = "E00";
end

ppCfg = struct();
ppCfg.name = string(name);
ppCfg.experimentGroup = string(experimentGroup);

% Classical morphological parameters (same defaults as config/defaultConfig.m).
ppCfg.openingRadiusPx = 1;
ppCfg.closingRadiusPx = 2;
ppCfg.minAreaPx = 20;

% Hysteresis thresholding parameters (disabled by default).
ppCfg.useHysteresis = false;
ppCfg.highMultiplier = 1.00;
ppCfg.lowMultiplier = 1.00;

% Confidence-aware connected-component filtering (disabled by default).
ppCfg.useConfidenceFilter = false;
ppCfg.standardMinAreaPx = 20;
ppCfg.smallMinAreaPx = 6;
ppCfg.strongPeakRatio = 1.35;
ppCfg.minMeanRatio = 0.00; % 0 disables secondary mean-score requirement.

% Optional limited shape-aware retention control (disabled by default).
ppCfg.useShapeControl = false;
ppCfg.shapeMinAreaPx = 10;
ppCfg.shapeMinAspectRatio = 2.5;
ppCfg.shapeMinPeakRatio = 1.25;
end
