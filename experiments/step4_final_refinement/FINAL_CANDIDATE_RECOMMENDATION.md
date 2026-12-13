# Final Candidate Recommendation & Production Integration Plan

**Project:** CENG471 ID17 — Fabric Defect Detection and Area Analysis Using Classical Image Processing Techniques  
**Team:** Zeynep Gerçekdoğan & Duhan Demir  
**Status:** Experimental Phase Concluded (`Steps 0–4` on `dev` split). Awaiting explicit team approval before production integration, configuration freeze, or final held-out evaluation.

---

## 1. Executive Architecture Decision (Smallest Justified Final System)

Keep the existing **four-detector application structure** (`Baseline`, `Gabor`, `GLCM`, `Improved`) intact—do **not** add extra experimental tabs or complex multi-stage pipelines to the GUI.

Promote **one** compact, explainable classical upgrade into the **`Improved`** detector (`Fourier F2 + DoG [2, 8] RMS`) paired with the **Step 4 Conservative Edge-Connected ROI** (`buf = 24`, symmetric striped-margin seed) and **Confidence-Aware Postprocessing (`ConfC8`)**, while retaining **`DoG [2, 8] + Step 4 ROI + P1 (O0, C0, Min20)`** as the ultra-stable conservative fallback.

### Component-by-Component Decision Matrix

| Component | Recommended Final Version | Rationale (Measured `dev` Evidence) |
|---|---|---|
| **Baseline** | **Refined with shared Step 4 Edge-Connected ROI** (keep exact `|I - mean_31| > 0.08` logic) | Step 1 proved clean ROI doubles Baseline Micro F1 (`0.0300 → 0.0603`), lifts `IoU≥0.10` (`0 → 22/63`), and cuts normal alarms (`28 → 15/28`) without changing its textbook formula. |
| **Gabor** | **Retain existing `P04-R Revised Gabor`** (`mean`, `thr=5`, `detectFabricROI`, Gauss OFF) as comparison baseline *(keep Original Gabor archived for audit comparison)* | Step 3 proved contrast normalization fixes illumination drift (`0010_006_02` FP `-42×`) yet cannot resolve weave-angle skew (`0030/0068/0069`) and runs at `~990 ms/img` with `11–16/28` alarms. `P04-R Revised` is the cleanest existing Gabor comparison (`Micro F1 0.1191`, `8/28` alarms). |
| **GLCM** | **Keep as documented coarse texture comparison method; optionally upgrade to `Step 4 ROI + W16 (stride 4) + Normal-Max threshold`** *(or retain original for strict historical baseline)* | Step 4 `E05` proved `W16 + RobustMaxThr` lifts GLCM from `0/63 → 9/63` (`IoU≥0.10`), cuts MAE `4×` (`80,760 → 20,343 px`), and cuts MedAE `8.6×` (`3,283 → 380 px`), but `758 ms/img` and `Micro F1 = 0.0244` keep it strictly a comparison detector (never merged into Improved). |
| **Improved Detector** | **Preferred Balanced:** `Fourier F2 + DoG [2, 8]` recalibrated RMS fusion (`E06_S4_BoundRef_Hybrid_RMS_ConfC8`) — **Fourier becomes an integral half of `Improved`** | Beats every simpler detector on Seed 42 (`IoU≥0.10: 36/63`, `Regions: 44/76`, `Micro F1: 0.1426`, `Macro IoU: 0.207`, `Small: 9/10`, `MAE: 1,666`, `±25%: 7/63`, `NA: 3/28`, `41.5 ms/img`) and across all 5 dev seeds (`IoU≥0.10: 36.2±1.5`, `Micro F1: 0.1424±0.0031`, `Small: 9.2±0.4`). |
| **ROI Policy** | **Step 4 Conservative Edge-Connected ROI (`detectEdgeConnectedROIv2Step4`)** with `transitionMarginPx = 24` and symmetric striped low-weave seed (`0.45 / 0.55 / 0.08`) | `0` erased images, `0` erased GT components, `3,556` excluded GT px (`95.75%` coverage, zero extra loss vs. Step 1), cuts Fabric `01` first-512 FP by **`53.9%`** (`33,975 → 15,648 px`), zero right-edge vignetting triggers. E02 confirmed `buf = 24` is required to prevent border alarms. |
| **Calibration** | **Normal-only Robust Per-Image Quantile Aggregation** (`q = 0.9999`, `T = median(q_j) + 1.5·max(1.4826·MAD(q_j), floor)`) + fabric-specific 2D FFT weave peak model (56 cal normals only) | Immune to single-scan calibration outliers; recalibrating the fused RMS score accounts for two-cue false-alarm opportunities cleanly. |
| **Postprocessing** | **Confidence-Aware Filtering (`ConfC8`) for Balanced Hybrid:** `open = 0, close = 0, stdMinArea = 20, smallMinArea = 10, peakRatio >= 1.35, meanRatio >= 1.18` *(for Fallback DoG: `open = 0, close = 0, minArea = 20`)* | Removes destructive `disk(1)` opening and halo-inflating `disk(2)` closing while recovering `9/10` tiny (`<20 px`) defects without exploding normal alarms. |
| **Area Analysis** | **Unchanged `src/analyzeDefects.m` & `src/evaluateMetrics.m`** | Fully compatible with logical masks in exact original image coordinates (`256×4096` and `256×3796`). |
| **GUI** | **Preserve existing 4-method dropdown & layout;** update `Improved` reference loader to accept the unified `improvedReference.mat` (Fourier peaks + DoG/F2/RMS thresholds) | Zero UI bloat; students show live detection, mask overlay, bounding boxes, and pixel area on any fabric scan in `< 60 ms`. |

---

## 2. Ranked Final Candidates & Exact Parameters

1. **Preferred Balanced Production Candidate (`E06_S4_BoundRef_Hybrid_RMS_ConfC8`):**
   - **Preprocessing:** `im2double` grayscale + spatial Gaussian `σ = 0.8` (`'replicate'`).
   - **ROI:** `numRowBands = 8`, `minBandAgreement = 6`, `smoothCols = 17`, `core = [0.45, 0.85]`, `flatStdRatio = 0.20`, `bgHGradRatio = 0.30`, `bgVGradRatio = 0.55`, `stripedHGradRatio = 0.45`, `stripedVGradRatio = 0.55`, `stripedMeanAbsMin = 0.08`, `edgeSeedCols = 16`, `minNormalRunCols = 32`, `transitionMarginPx = 24`, `maxTrimFraction = 0.35`, `maxTotalTrimFraction = 0.50`.
   - **Cue 1 (Fourier F2):** `256×256` normal PSD, `8` conjugate-symmetric Gaussian notches (`dcExcludeFreq = 0.035`, `minPeakSep = 0.035`, `notchSigma = 0.025`, `lowFreqStopSigma = 0.012`, `padPx = 32` mirror padding), smoothed residual `|G_1.0 * R_fourier|`, robust `T_F2`.
   - **Cue 2 (DoG `[2, 8]`):** `|G_2 * J - G_8 * J|` on retained ROI columns (`'symmetric'` padding), robust `T_DoG`.
   - **Fusion:** $S_{\text{RMS}} = \sqrt{\tfrac{1}{2}((S_{F2}/T_{F2})^2 + (S_{\text{DoG}}/T_{\text{DoG}})^2)}$, recalibrated on normals (`q = 0.9999`, `k = 1.5`, `floor = 0.02`).
   - **Postprocessing:** `open = 0`, `close = 0`, keep 8-connected component if `area >= 20` OR (`area >= 10` AND `peak/T >= 1.35` AND `mean/T >= 1.18`).
2. **Conservative Fallback (`E06_S4_BoundRef_DP1`):** Same Step 4 ROI + `DoG [2, 8]` only + robust `k = 1.5` + `open = 0, close = 0, minArea = 20`. Use if strictest normal-alarm stability (`2.0 ± 1.0 [1..3]` across 5 seeds, `20.9 ms/img`, `IoU≥0.50 = 10/63`) or absolute simplicity (no FFT) is prioritized over small-defect recall (`7/10` vs. `9/10`) and Macro IoU (`0.186` vs. `0.207`).
3. **High-Sensitivity Alternative (`E06_S4_BoundRef_Hybrid_Max_ConfC8`):** Identical to Preferred Balanced except `max(Z_F2, Z_DoG)` fusion instead of RMS — reaches `IoU≥0.10 = 38/63` (matching Pilot A with **0** erased images!), `Macro IoU = 0.213`, `±25% = 8/63` at `4/28` normal alarms.
4. **Methods to Discard (Do Not Enter Production):**
   - Step 3 raw fine/wide DoG (`[0.7, 2]`, `[1, 3]`, `[6, 18]`), 3-scale Max DoG, directional elongated DoG (`E05`), and general regional texture detectors (`E06`).
   - Step 4 regional periodic-to-total ratio branch (`E01 R1–R5` & gated Hybrid: solves `0102_010_03` up to `IoU = 0.403`, but weave-skew FP explosions on `0025`/`0085` degrade global Micro F1 and MAE).
   - Step 4 reduced ROI buffers (`buf = 0, 12`: double-to-triple normal alarms).
   - Step 3 contrast-normalized Gabor (`G5–G7`: `~990 ms/img`, `11–16/28` alarms).
   - Historical `Pilot A` (`5` completely erased defective images, `7` erased GT components).

---

## 3. Minimal Production Integration Map (For Next Approved Task)

Do **not** copy experiment runners (`runStep*`, `writeStep*`, `generateStep*`) into `src/`. Promote only reusable, minimal production functions:

| Target File | Action | Purpose |
|---|---|---|
| `config/defaultConfig.m` | Update defaults | Add `roi` struct (Step 4 edge-connected params), `improved.fourier` struct, `improved.fusionMode = 'rms'`, and `improved.postprocessing` (`ConfC8`) without breaking existing fields. |
| `src/detectFabricROIv2.m` *(or new `src/detectEdgeConnectedROI.m`)* | Promote logic | Clean production version of `detectEdgeConnectedROIv2Step4.m` (single reusable ROI module for `Improved` and optionally `Baseline`/`GLCM`). |
| `src/fourierWeaveSuppress.m` *(new)* | Promote logic | Clean, minimal production version of `fourierWeaveModel.m` (`fit` + `apply` with conjugate symmetry & mirror padding). |
| `src/improvedScore.m` & `src/detectImproved.m` | Update | Compute `DoG [2, 8]` + `Fourier F2` RMS score inside ROI (preserving backward compatibility when only a DoG-only reference is passed). |
| `src/postprocessMask.m` | Extend optionally | Support optional `(score, threshold)` confidence-aware branch (`ConfC8`) while preserving exact 2-argument `(mask, cfg)` legacy behavior for `Baseline`/`Gabor`/`GLCM`. |
| `experiments/calibrateImproved.m` | Update | Fit fabric-specific Fourier weave models + robust `DoG`, `F2`, and fused `RMS` thresholds strictly on normal `dev` calibration images and save to `results/calibration/improvedReference.mat`. |
| `src/runDetection.m` | Minimal wiring | Pass `score` and fabric `threshold` into `postprocessMask` for `Improved`; keep existing output struct (`mask`, `score`, `roi`, `defects`, `runtimeSec`) unchanged. |
| `app/` (GUI) | Minimal check | Verify GUI loads updated `improvedReference.mat`, displays masks/boxes/areas cleanly, and passes `testGui` interactively. |
| `tests/` | Add unit tests | Promote core synthetic tests from `testStep1–4Synthetic` into `tests/`; run full non-held-out regression suite before any held-out evaluation. |
| Report & Presentation | Update after freeze | Replace draft detection metrics/figures with frozen production `dev` + (after approval) single-shot `test` results; include `fig03` (Fabric `01` ROI) and `fig04` (`0016` halo) style visuals. |

---

## 4. Candidate Freeze Checklist (Do Not Freeze Without Team Approval)

- [ ] **Algorithm version:** `Improved v2 (Fourier F2 + DoG [2,8] RMS)` (or Conservative Fallback `DoG [2,8] + P1`) approved by both students.
- [ ] **ROI parameters:** `detectEdgeConnectedROIv2Step4` (`8` bands, `6/8` agree, `smoothCols=17`, `buf=24`, striped seed `0.45/0.55/0.08`, `maxTrim=0.35`).
- [ ] **Calibration procedure:** `56` normal `dev` images (`seed = 42`, `8` per fabric `00–06`), robust `q = 0.9999, k = 1.5 MAD`, zero GT/defective leakage.
- [ ] **Detector & fusion parameters:** `DoG [2, 8]` + `Fourier F2 (K=8, sigmaF=0.025, dcSigma=0.012, pad=32, smooth=1.0)`, `RMS` fusion recalibrated on normals.
- [ ] **Postprocessing parameters:** `open = 0, close = 0, stdMinArea = 20, smallMinArea = 10, peakRatio >= 1.35, meanRatio >= 1.18`.
- [ ] **Supported fabric types:** All 7 AFID fabrics (`00–06`) and arbitrary widths (`4096` & `3796`).
- [ ] **Dataset split protocol:** `147` `dev` (development/selection only); `97` held-out `test` strictly untouched until single-shot final evaluation after freeze.
- [ ] **Regression checks before freeze:** `checkcode` = 0, all synthetic unit tests PASS, `verifyEvidence` PASS, interactive GUI smoke test PASS.

---

## 5. Unresolved Limitations to State Honestly in Final Report
1. **Large class-`010` broken-pick interiors (`59,518` GT px = `71.1%` of dev GT):** Still largely undetected by the general-purpose detector (capping pooled Micro F1 around `0.143`); E01 proved `0102_010_03` is physically detectable via periodic-to-total ratio (`IoU = 0.403`), but localized weave-skew false positives on other scans prevent safe general integration without machine learning or adaptive frequency tracking.
2. **Remaining partial ROI exclusion (`3,556` GT px, `95.75%` coverage):** Four wide Fabric `03` defects extend into the left selvage/transition zone (`0` completely erased images/components).
3. **Remaining Fabric `01` left-margin FPs (`15,648` px on `0005` & `0092`):** Intentionally retained conservatively rather than risking aggressive cropping of full-height defects.
4. **Multi-seed normal-alarm spread under `ConfC8` (`4.2 ± 3.0 [0..8]`):** Primarily driven by small-component acceptance (`10–19 px`) and Fabric `04` calibration spread (`LOO CV = 13.19%`); conservative fallback `E06_S4_BoundRef_DP1` offers tighter alarm stability (`2.0 ± 1.0 [1..3]`) when preferred.
