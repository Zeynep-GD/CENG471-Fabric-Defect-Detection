# CENG471 ID17 — R07-B evaluation protocol

**Completed on 2026-12-16. Do not run the held-out evaluation again.** Frozen commit `cfb523072ba88dbf793494bcd24bb422ae65566e`; 388/388 image-method evaluations, 0 errors. Evidence: [freeze record](../results/final/freeze_record.md) and [official outputs](../results/final/test_20261216_164347/). Results: [handover summary](HANDOVER_ZEYNEP.md).

**Approval record.** Duhan stated in chat on 2026-12-16 that the freeze and the run were approved jointly by Zeynep and Duhan. No separate written approval by Zeynep is present in this repository.

**Launch record.** The first launch failed on shell quoting before `evaluateFinal` was entered (0/388, no data read). The second launch, approved by Duhan, is the only evaluation run.

## Methods and data

All four methods require a known fabric and an 8-bit grayscale scan. The comparison methods process Step 4 + edge14 retained columns after Gaussian smoothing (sigma 0.8), then reconstruct in full coordinates. The strict threshold is the maximum upper endpoint over eight normal scans after 11 component-aware bisections per scan.

| Method | Selected version and settings |
|---|---|
| Baseline | baseline_cal20, 31×31 replicated local mean residual, opening 1, closing 2, min20 |
| Gabor | gabor_cal6, 48 px symmetric padding, 4/8/16 px × 0/45/90/135°, every 16th linear sample, population z-RMS, min6 |
| GLCM | glcm_smallWindow, 12×12 stride 4, 16 levels, four directions, maximum robust deviation and maximum over covering windows, min6 |
| Improved | improved_marginAB, DualStrict with its original calibration and internal ROIs, empty-branch recovery, compact local refinement, union with unchanged ribbon |

Both min6 paths use only 8-connected area removal. See [configuration](../config/defaultConfig.m) and [calibration](../experiments/selectedReferences.m). The historical quantile study is available with `evaluateDev('Legacy',true,...)` and legacy direct calls with `cfg.general.legacy=true`.

Seed 42 selects [56 exact development normals](../audit/cal.csv). The remaining 91 dev images support integration checks. Score full frames against canonical GT. Report imageRecall (nonempty prediction) separately from gtHitRate (positive pixel overlap, also the historical defectiveImageDetectionRate). Report the full set first and the sensitivity row excluding 0080_036_01 separately. The 97-image held-out split (41 defective, 56 normal) was used for one run.

## Pre-run checklist (historical, completed)

1. Verify the local freeze commit and clean `src`, `config`, `experiments`, manifest and calibration ID list. Check MATLAB R2026b + Image Processing Toolbox.
2. Verify that the original data and canonical annotations are already installed on the final machine. The evaluator checks file presence once armed. Do not preview held-out inputs or change its manifest. A fresh setup for development is described in [audit setup](../audit/README.md).
3. Check that `results/final/` has no prior test reservation. Preserve the folder after a real run.
4. Obtain explicit approval for the run from both team members after Zeynep's review. The command below was run once from the frozen checkout. It is kept for the record only.

```matlab
addpath('experiments')
evaluateFinal('Split',"test",'ConfirmTest',true)
```

Process errors are logged. A failed defect is a miss and a failed normal is counted as a failed normal decision in the alarm rate. Pixel totals use available counts. Keep all error rows and discuss any missing metrics. The output contains protocol and commit, references and thresholds, all per-image and per-fabric data, aggregate confusion counts, F1/IoU, hit and alarm rates, IoU ≥0.10/0.50 counts, area MAE and ±25% counts, runtime and ranked examples. The tracked `results/final/test_20261216_164347/` folder makes the evaluator refuse another test run; keep it. Carry these results into the report and slides. Keep dev and held-out results separate.
