# CENG471 ID17 — Frozen evaluation protocol

**Current state:** Duhan approved DualStrict as Improved. The held-out run awaits Zeynep's review and explicit run approval from both team members.

## Methods and data

| Method | Frozen setting |
|---|---|
| Baseline | Local 31×31 mean, absolute residual >0.08. |
| Gabor | Wavelengths 4, 8, 16 px × directions 0°, 45°, 90°, 135°. Normal channel z-RMS >3. |
| GLCM | 32×32 window, stride 8, 16 bins, four offsets. Normal feature z-RMS >3. |
| Improved (DualStrict) | Gaussian preprocessing σ 0.8, Step 4 ROI plus left-edge guard, F2 and DoG 2/8 RMS, normalized DoG 3/12, repeating-weave branch, 50 px area-only bypass. |

The three comparison methods use original cleanup (opening radius 1, closing radius 2, minimum area 20 px). The optional common ROI is off. Improved uses its own masking and cleanup. No generic cleanup follows its union. Full parameters and formulas are in the [study guide](DEV_CANDIDATES_TR.md) and the fixed code reached from [runDetection](../src/runDetection.m), [detect14](../experiments/dev14/detect14.m) and [fit14](../experiments/dev14/fit14.m).

Seed 42 selects eight normals per fabric. [56 exact IDs](../audit/cal.csv) are shared by the GUI and final evaluation. Baseline needs no calibration. Fit normal references before reserving a run. The held-out split comprises 97 frames (41 defects, 56 normals). Evaluate every accepted image and every method. Compute full-frame predictions against original canonical GT. The predeclared sensitivity row omits 0080_036_01 when present and is reported alongside the primary all-image result. No parameter adjustment follows the test.

## Readiness before approval

1. Verify the local freeze commit and clean `src`, `config`, `experiments`, manifest and calibration ID list. Check MATLAB R2026b + Image Processing Toolbox.
2. Verify that the original data and canonical annotations are already installed on the final machine. The evaluator checks file presence once armed. Do not preview held-out inputs or change its manifest. A fresh setup for development is described in [audit setup](../audit/README.md).
3. Check that `results/final/` has no prior test reservation. Preserve the folder after a real run.
4. Obtain explicit approval for the run from both team members after Zeynep's review. Only then run the command below from the frozen checkout.

```matlab
addpath('experiments')
evaluateFinal('Split',"test",'ConfirmTest',true)
```

Process errors are logged. A failed defect is a miss and a failed normal is counted as a failed normal decision in the alarm rate. Pixel totals use available counts. Keep all error rows and discuss any missing metrics. The output contains protocol and commit, references and thresholds, all per-image and per-fabric data, aggregate confusion counts, F1/IoU, hit and alarm rates, IoU ≥0.10/0.50 counts, area MAE and ±25% counts, runtime and ranked examples. Carry these results into the prepared report and slides. Keep dev and held-out results separate.
