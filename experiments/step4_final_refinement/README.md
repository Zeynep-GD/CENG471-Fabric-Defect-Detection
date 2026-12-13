# Step 4 — Targeted Final Detector Refinement and Production Candidate Selection

**Project:** CENG471 ID17 — Fabric Defect Detection and Area Analysis Using Classical Image Processing Techniques  
**Team:** Zeynep Gerçekdoğan & Duhan Demir  
**Scope:** Tightly focused, hypothesis-driven final refinement stage (`E00`–`E07`) strictly inside `experiments/step4_final_refinement/` using the verified `dev` split (`seed = 42`: `56` normal calibration, `91` evaluation = `28` normal + `63` defective, `76` GT components, `83,711` GT pixels; `E07` multi-seed stays inside the `147` `dev` images). All production (`src/`, `app/`, `config/`), Step 1–3, audit, report, presentation, and `97` held-out `test` files remain untouched.

> For detailed technical foundations of Edge-Connected ROI, robust calibration, postprocessing morphology/confidence filtering, and 2D Fourier weave suppression, refer to `experiments/step1_roi_ablation/README.md`, `experiments/step2_postprocessing/README.md`, and `experiments/step3_detector_improvement/README.md`.

---

## 1. Remaining Problems Targeted in Step 4

Step 3 left five concrete, high-impact questions:
1. **Large texture-disruption defects (`E01`):** Five class-`010` scans (`0072, 0073, 0075, 0102, 0105`) account for `59,518 / 83,711` (`71.1%`) of all dev GT pixels. Step 3 showed `Reg_PeriodicEnergy_ImgNorm_W32` detects `8,220` interior TP on `0102_010_03` (`0` FP) but creates `902k` FP globally. Can a contrast-invariant **periodic-to-total energy ratio** with strict spatial support retain that gain safely?
2. **Partial ROI GT exclusion (`E02`):** Step 1's `detectEdgeConnectedROI` has `0` erased images and `0` erased components, but excludes `3,556` GT pixels (`4.25%`) across four Fabric `03` scans (`0072: 27`, `0073: 69`, `0075: 97`, `0102: 3,363`). Does reducing `transitionMarginPx` (`[0, 12, 24]`) improve the overall trade-off without reintroducing border alarms?
3. **Fabric `01` left-boundary artifacts (`E03`):** Step 3's balanced Hybrid still produces `33,975` FP pixels inside columns `1..512` of Fabric `01` because the metallic/striped roller margin to the left of the fabric has horizontal weave gradient ratio `0.35–0.39` (just above Step 1's `0.30` background threshold) and bright column-mean offset (`+0.14..+0.21`). Can a **general, symmetric** boundary seed eliminate these artifacts with zero extra GT loss?
4. **Hybrid calibration stability (`E04`):** Across 5 dev seeds (`7, 19, 42, 71, 101`), Step 3's balanced Hybrid (`k = 1.5 MAD`, `ConfC8`) averaged `4.2 ± 3.0 [0..8]` normal alarms vs. `2.0 ± 1.0 [1..3]` for `Ref_D_P1`. Can a modestly stricter calibration (`k = 2.5 MAD`, normal-max) or stricter small-component filter (`ConfStrict: 1.50/1.25`) stabilize alarms without erasing small-defect recovery?
5. **Weak GLCM baseline (`E05`):** Step 1 ROI-clean GLCM (`32×32, stride 8, z > 3`) yields `0/63` at `IoU ≥ 0.10`, `11/28` normal alarms, and `80,760 px` MAE. Can normal-max thresholding, a smaller `16×16` window (`stride 4`), or directional (`H`/`V`) GLCM features make GLCM a stronger comparison method?

---

## 2. Implemented Refinements & Mathematical Operations

### E01 — Periodic-to-Total Texture Energy Ratio (`computeRegionalTextureRatioStep4.m`)
For ROI-normalized local box window $W \in \{32, 64\}$:
$$E_{\text{periodic}}(x,y) = \sqrt{\frac{1}{N_W}\sum_{(u,v)\in W \cap R} I_{\text{periodic}}(u,v)^2}, \qquad E_{\text{total}}(x,y) = \sqrt{\frac{1}{N_W}\sum_{(u,v)\in W \cap R} I_{\text{hp}}(u,v)^2}$$
$$R_{\text{periodic}}(x,y) = \frac{E_{\text{periodic}}(x,y)}{\max(E_{\text{total}}(x,y),\, 0.01)}$$
where $I_{\text{hp}} = I - G_4 * I$ removes slow shading and $I_{\text{periodic}}$ is the Step 3 Fourier-extracted weave component. Because numerator and denominator scale linearly with local contrast, $R_{\text{periodic}}$ cancels contrast drift. Evaluated variants: `R1` drop (`W=32`), `R2` two-sided (`W=32`), `R3` drop (`W=64`), `R4` multi-scale consensus $\min(Z_{32}, Z_{64})$, and `R5` image-median-normalized drop $\max(0, \text{median}_R(R_{\text{periodic}}) - R_{\text{periodic}}) / s_{\text{ref}}$ (`W=64`), all calibrated on 56 normals at $q = 1.0$ (`median(max) + 1.5·MAD`) with minimum regional support `400 px`, plus gated Hybrid unions (`1.00×` and `1.20×` regional threshold).

### E02 & E03 — Controlled Buffer & Conservative Symmetric Boundary Seed (`detectEdgeConnectedROIv2Step4.m`)
- **E02:** Evaluates `transitionMarginPx ∈ {0, 12, 24}` with full normal recalibration.
- **E03:** Adds one general, left/right-symmetric background seed (`useStripedMarginSeed = true`): if classic flat/low-weave background (`bgVotes >= 6`) does not seed an edge, trimming starts **only if** all outer `16` edge columns simultaneously satisfy:
  1. At least `6 of 8` horizontal row bands have suppressed 2D micro-weave (`colHGrad < 0.45 * refHGrad` AND `colVGrad < 0.55 * refVGrad`), **AND**
  2. Full-column smoothed intensity shifts clearly from the interior fabric core (`|colMeanFull - refMeanFull| > 0.08`), **AND**
  3. Walking inward reaches a sustained `32`-column normal fabric run within `maxTrimFraction = 0.35`.  
  No fabric-ID exceptions, fixed column crops, or per-image masks are used.

### E04 — Hybrid Calibration & Operating-Point Stability (`runStep4Refinement.m`)
Compares five predefined settings on `E08_F2_plus_DoG28_RMS`: `Cal0` (`k=1.5, ConfC8`), `Cal1` (`k=2.5, ConfC8`), `Cal2` (`k=1.5, ConfStrict: peak>=1.50, mean>=1.25`), `Cal3` (`k=1.5, P1 Min20`), and `Cal4` (`q=1.0, k=0.5, ConfC8`), plus per-fabric leave-one-calibration-image-out (LOO) threshold CV analysis.

### E05 — Limited Classical GLCM Refinement (`runGLCMStep4.m`)
Strictly enforces 100%-in-ROI window acceptance via `integralImage(double(~roi))` and compares:
1. `OrigW32_FixedZ3` (`32×32, stride 8`, 4 averaged offsets, `z > 3.0`).
2. `W32_RobustMaxThr` (same features + normal-calibrated per-image maximum threshold `median(max) + 1.5·MAD`).
3. `W16_RobustMaxThr` (`16×16, stride 4` [preserving 75% overlap] + normal-max threshold).
4. `W16_Directional_RobustMaxThr` (`16×16, stride 4`, separate horizontal `[0 1]` and vertical `[-1 0]` features [8 channels] + normal-max threshold).

---

## 3. Actual Experimental Results (`dev` 56 Cal / 91 Eval)

### Summary of Individual Refinements (`E00`–`E05`)
- **E00 (Reference Verification):** Exact match (`|diff| = 0.00e+00`) against saved Step 3 bundle for `Ref_D_P1`, `CandA_Hybrid_RMS_ConfC8`, `CandD_Hybrid_Max_ConfC8`, and `CandC_Fourier_F2_Min10`.
- **E01 (Large `010` Periodic Ratio — REJECTED):** `E01_R5_PerRatioImgNorm_W64_Min400` achieved **`12,300` TP, `0` FP (`IoU = 0.403`)** on `0102_010_03` with only `1/28` normal alarm! However, localized fabric weave-angle skew on `0025_019_02` (`313,879` FP) and `0085_030_02` (`228,838` FP) added `590k` FP overall, and `0072/0073/0075/0105` remained at `0` TP. Even strictly gated (`Gate1p20`), `Hybrid + R5` collapsed Micro F1 (`0.1258 → 0.0534`) and bloated Area MAE (`1,898 → 9,290 px`). **Rejected.**
- **E02 (Transition Buffer — `24 px` CONFIRMED):**
  - `Buf = 0`: `ExcGT = 2,027` (-43%), but normal alarms exploded (`DP1: 2→5/28`, `Hybrid: 3→8/28`).
  - `Buf = 12`: `ExcGT = 2,731` (-23%), but normal alarms still doubled (`DP1: 2→5/28`, `Hybrid: 3→6/28`).
  - `Buf = 24`: `ExcGT = 3,556`, clean `DP1: 2/28` and `Hybrid: 3/28`. **`24 px` retained.**
- **E03 (Conservative Boundary Seed — VALIDATED & RETAINED):** Triggered on **exactly 5** striped non-fabric left margins across all `147` dev images (`0004, 0006, 0089, 0091, 0093` — `0` right-side triggers, `0` calibration triggers, **`0` additional excluded GT pixels [`3,556` unchanged]**, **`0` erased images/components**). Slashed Fabric `01` first-512 FP by **`53.9%`** (`33,975 → 15,648 px`), lifting balanced Hybrid Micro F1 (`0.1258 → 0.1426`), `IoU ≥ 0.10` (`35 → 36/63`), Macro IoU (`0.203 → 0.207`), and reducing MAE (`1,898 → 1,666 px`) and MedAE (`199 → 188 px`) at unchanged `3/28` normal alarms.
- **E04 (Calibration Stability):** LOO threshold CV across fabrics averaged `2.61%`, peaking at `13.19%` on Fabric `04`. On 5 dev seeds (`E07`), `ConfStrict` (`3.2 ± 2.2 [0..6]`) and `k=2.5` (`3.6 ± 2.6 [0..7]`) modestly narrowed alarm variance vs. `ConfC8` (`4.2 ± 3.0 [0..8]`), at the trade-off of dropping `IoU ≥ 0.10` (`36.2 → 33.0–33.2`) and small defects (`9.2 → 7.2–8.0`).
- **E05 (Limited GLCM — COMPARISON METHOD ONLY):** `GLCM_W16_RobustMaxThr` lifted GLCM from `0/63 → 9/63` (`IoU ≥ 0.10`), cut MAE 4× (`80,760 → 20,343 px`), MedAE 8.6× (`3,283 → 380 px`), and doubled Micro F1 (`0.0105 → 0.0244`), yet remained far below DoG/Fourier (`758 ms/img`). Excluded from Hybrid; documented as refined classical comparison option.

### E06 Seed-42 & E07 5-Seed Robustness Summary (`results/metrics/step4_final_refinement/robustness_summary.csv`)

| Candidate | Seed-42 IoU≥0.10 | Seed-42 Micro F1 | Seed-42 Macro IoU | Seed-42 NA /28 | Seed-42 MAE | 5-Seed IoU≥0.10 | 5-Seed Micro F1 | 5-Seed Macro IoU | 5-Seed NA [Min..Max] | 5-Seed Small /10 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `Ref_D_P1` (Step 2) | 31 | 0.1183 | 0.180 | 2 | 2,142 | 30.4 ± 0.5 | 0.1191 ± 0.0020 | 0.174 ± 0.004 | **2.0 ± 1.0 [1..3]** | 5.8 ± 1.1 |
| `E06_S4_BoundRef_DP1` *(Fallback)* | 32 | 0.1346 | 0.186 | **2** | 1,854 | 31.4 ± 0.5 | 0.1370 ± 0.0033 | 0.179 ± 0.004 | **2.0 ± 1.0 [1..3]** | 5.8 ± 1.1 |
| `CandA_Hybrid_RMS_ConfC8` (Step 3) | 35 | 0.1258 | 0.203 | 3 | 1,898 | 35.2 ± 1.5 | 0.1235 ± 0.0026 | 0.206 ± 0.012 | 4.2 ± 3.0 [0..8] | 9.2 ± 0.4 |
| **`E06_S4_BoundRef_Hybrid_RMS_ConfC8`** *(Winner)* | **36** | **0.1426** | **0.207** | **3** | **1,666** | **36.2 ± 1.5** | **0.1424 ± 0.0031** | **0.209 ± 0.012** | 4.2 ± 3.0 [0..8] | **9.2 ± 0.4** |
| `E06_S4_BoundRef_Hybrid_k2p5_ConfC8` | 32 | 0.1475 | 0.186 | 3 | 1,551 | 33.2 ± 1.6 | 0.1469 ± 0.0033 | 0.198 ± 0.015 | 3.6 ± 2.6 [0..7] | 8.0 ± 0.7 |
| `E06_S4_BoundRef_Hybrid_ConfStrict` | 32 | 0.1449 | 0.191 | 3 | 1,616 | 33.0 ± 1.9 | 0.1447 ± 0.0021 | 0.196 ± 0.015 | 3.2 ± 2.2 [0..6] | 7.2 ± 0.4 |

---

## 4. New MATLAB Functions Explained

| Function | Purpose | Inputs | Outputs | Why Used Here | Small Example | Limitations |
|---|---|---|---|---|---|---|
| `integralImage` | 2D summed-area table (cumulative sums) | `(A)` 2D numeric matrix | `(H+1)×(W+1)` double integral image | Verifies 100%-in-ROI GLCM window membership in $O(1)$ per window without loops | `ii = integralImage(double(~roi));` | Requires 1-based offset indexing (`r+w, c+w`); floating-point precision matters for huge arrays |
| `movmean` | 1D sliding arithmetic average | `(x, k, dim, 'Endpoints','shrink')` | Smoothed array of same size | Suppresses single-yarn oscillation when measuring column brightness/gradient profiles for ROI margin consensus | `cm = movmean(mean(I,1), 17, 2, 'Endpoints','shrink');` | Smooths sharp step transitions by `~k/2` pixels, requiring transition-ridge walking |
| `hypot` | Numerically safe Euclidean norm $\sqrt{a^2+b^2}$ | `(a, b)` | Nonnegative norm | Combines within-image and between-image normal texture dispersion cleanly without overflow/underflow | `sc = hypot(withinMad, betweenMad);` | Assumes orthogonal/independent variance components as a conservative upper scale |
| `bwareaopen` | Removes 8-connected binary components `< P` px | `(BW, P, 8)` | Cleaned logical mask | Enforces sustained regional support (`400 px`) in E01 periodic-ratio experiments | `m = bwareaopen(raw, 400, 8);` | Fixed pixel cutoff cannot distinguish large weave-skew FP patches from large defects |

---

## 5. Reproduction Commands & Computational Cost

```matlab
addpath('experiments/step4_final_refinement');
testStep4Synthetic;                 % 15 isolated synthetic unit tests (~15 s)
out = runStep4Refinement(true);     % Full E00-E07, 15 CSVs, shortlist .mat, 6 PNGs
```
- **Per-Image Detector Runtime:** `E06_S4_BoundRef_Fourier_F2_Min10` `8.9 ms`; `E06_S4_BoundRef_DP1` `20.9 ms`; `E06_S4_BoundRef_Hybrid_RMS_ConfC8` `41.5 ms`; `GLCM W16` `758 ms`.
- **Full Recommendation & Production Integration Plan:** See [FINAL_CANDIDATE_RECOMMENDATION.md](file:///c:/Users/zrgd0/Desktop/PROJELERIM/CENG471-Fabric-Defect-Detection/experiments/step4_final_refinement/FINAL_CANDIDATE_RECOMMENDATION.md).

**External References & AI Coding Assistance Disclosure:** Classical Fourier weave analysis (Chan & Pang 2000; Tsai & Hsieh 1999; Tsai & Huang 2003), AITEX benchmark (Silvestre-Blanes et al. 2019), classical GLCM (Haralick et al. 1973), and MathWorks Image Processing Toolbox documentation. All isolated Step 4 scripts, synthetic tests, diagnostic figures, CSV reports, and recommendations were produced with AI coding assistance (Antigravity / Gemini) strictly on the `dev` split with zero modifications to production, Step 1–3, or held-out files.
