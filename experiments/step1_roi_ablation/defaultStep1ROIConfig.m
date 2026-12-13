function roiCfg = defaultStep1ROIConfig()
%DEFAULTSTEP1ROICONFIG Default settings for the edge-connected fabric ROI.
% All parameters are intentionally simple, physically motivated starting
% values designed from normal calibration margin statistics rather than
% per-image tuning.

% Horizontal row-band partitioning for vertical consensus.
roiCfg.numRowBands = 8;          % Split image height into 8 horizontal bands.
roiCfg.minBandAgreement = 6;     % Require at least 6 of 8 bands to agree.

% Horizontal smoothing and central fabric reference interval.
roiCfg.smoothCols = 17;          % Column moving-average width (pixels).
roiCfg.coreStartFraction = 0.45; % Start of interior fabric reference span.
roiCfg.coreEndFraction = 0.85;   % End of interior fabric reference span.

% Band-level non-fabric background criteria (relative to central fabric).
roiCfg.flatStdRatio = 0.20;      % Near-flat background: std < 20% of core std.
roiCfg.bgHGradRatio = 0.30;      % Low horizontal weave texture: < 30% of core.
roiCfg.bgVGradRatio = 0.55;      % Low vertical weave texture: < 55% of core.

% Boundary transition ridge criteria (applied only adjacent to confirmed bg).
roiCfg.transStdRatio = 1.65;     % Sharp edge step: std > 165% of core std.
roiCfg.transHGradRatio = 1.35;   % Strong horizontal step gradient at border.
roiCfg.transMeanAbsMin = 0.07;   % Minimum absolute mean shift at transition.
roiCfg.transMeanMadFactor = 4.0; % Robust mean shift threshold in MAD units.

% Edge-connectivity walk and conservative safety limits.
roiCfg.edgeSeedCols = 16;        % Background must begin within outer 16 cols.
roiCfg.minNormalRunCols = 32;    % Stop once 32 consecutive fabric cols appear.
roiCfg.transitionMarginPx = 24;  % Buffer (~3*sigma of DoG outer scale = 8 px).
roiCfg.maxTrimFraction = 0.35;   % Refuse single-side trim above 35% of width.
roiCfg.maxTotalTrimFraction = 0.50; % Refuse combined trim above 50% of width.

% Diagnostic-only width (px) of the near-border selvage/transition zone
% inside the retained ROI, used strictly for spatial FP reporting.
roiCfg.diagnosticSelvageWidthPx = 48;
end
