# Step 0 & Step 1 — Diagnostic Validation, Edge-Connected Fabric ROI and Robust Calibration

**Project:** CENG471 ID17 — Fabric Defect Detection and Area Analysis Using Classical Image Processing Techniques  
**Scope:** Isolated Step 0 (diagnostic harness + reproduction) and Step 1 (ROI + robust calibration controlled ablation)  
**Data Split:** Strictly verified seed-42 `dev` split (`56` normal calibration, `91` evaluation = `28` normal + `63` defective; `97` held-out `test` images remain strictly closed and untouched).

---

## 1. Current Problem & Root-Cause Hypotheses

Previous independent audits (`audit/DENETIM.md`) established that while the GUI, dataset manifest, and four classical detectors work, pixel-level localization and defect area estimation were unreliable (`Improved` production micro F1 = `0.0844`, `IoU ≥ 0.50` on only `2/63` images, `97.7%` of false positives inside the first `512` columns).

Step 0 and Step 1 test four specific hypotheses:
1. **Unreported / Dual ROI Failure:** `detectFabricROIv2` stops too early on textured or streaked margins (leaving `left = 0` on fabrics `04` and `06`, and `80` px on `0005_002_01`), while also clipping `1,971` GT pixels on `0102_010_03` without `evaluateDev` reporting the loss. Conversely, the audit's `ROI A` removes left-border FPs but jumps across normal fabric to completely erase `5` real defective images (`6,602` GT pixels lost).
2. **Contaminated Normal Calibration:** When `detectFabricROIv2` leaves border transitions inside calibration ROIs, `calibrateImproved` (`q = 0.9999`) inflates thresholds by `2.7×–5.0×` on fabrics `00`, `02`, `04`, and `06`, blinding the detector to real defects. Similarly, unmasked blank margins in `calibrateGLCM` inflate feature standard deviations (`texture.std`), suppressing all real defect z-scores below `3.0` (`0/63` hits).
3. **Robust Calibration Sensitivity:** Pooled extreme quantiles (`q = 0.9999`) or raw means/standard deviations are vulnerable to single outlier normal scans; median/MAD-based calibration may stabilize thresholds.
4. **Gabor's Non-Border Failure:** Because only `9.2%` of Gabor's `5.41M` FPs lie in the first `512` columns, ROI cleaning alone is hypothesized to be insufficient for Gabor without contrast normalization (deferred to Step 3).

---

## 2. Original Detector Configurations (Fixed Baseline Settings)

All production parameters from `config/defaultConfig.m` remain unchanged during Step 1:
- **Preprocessing:** `im2double` grayscale + spatial Gaussian smoothing (`σ = 0.8` px, `'replicate'` padding).
- **Baseline:** `|I − mean_31×31(I)| > 0.08`, full-image ROI (`useFabricROI = false`).
- **Original Gabor:** `λ = [4, 8, 16]` px × `θ = [0, 45, 90, 135]°` (12 channels, `SpatialFrequencyBandwidth = 1`, `SpatialAspectRatio = 0.5`), pooled mean/std per channel, `z-RMS > 3`, full-image ROI.  
  *Distinction from optional revised Gabor:* A local `results/calibration/gaborReference_revised.mat` file exists (`scoreAggregation = 'mean'`, `scoreThreshold = 5`, `useFabricROI = true`). Step 0 and Step 1 strictly evaluate **Original Gabor** (`rms`, threshold `3`).
- **Original GLCM:** `32×32` sliding windows, stride `8`, `16` gray levels, symmetric co-occurrence averaged over 4 offsets `[0 1; -1 1; -1 0; -1 -1]`, 4 features (`contrast`, `correlation`, `energy`, `homogeneity`), `z-RMS > 3`, max-painted onto pixels, full-image ROI.
- **Improved DoG 2/8:** Internal `detectFabricROIv2` + `|G_2 ∗ J − G_8 ∗ J|` on retained columns (`symmetric` padding), thresholded at fabric-specific `q = 0.9999` of normal ROI pixels.
- **Shared Postprocessing (held fixed in Step 1):** `imopen(disk, r=1)` → `imclose(disk, r=2)` → `bwareaopen(mask, 20, 8)`.

---

## 3. Experimental Design & Data Safety

- **Split Enforcement (`loadDevSplitStep1.m`):** Filters `dataset/manifest.csv` to `split == "dev"` immediately, runs `splitGaborDevelopment(devAll, 42)`, and asserts exact 1-to-1 ID equality with `audit/cal.csv` (`56` normal images: 7 fabrics × 8) and `audit/eval.csv` (`91` images: `28` normal + `63` defective containing `76` GT components and `83,711` GT pixels).
- **Four-Configuration Controlled Ablation:**
  - **Config A (`A_Original`):** Existing production ROI + existing calibration.
  - **Config B (`B_ROI_Only`):** New `detectEdgeConnectedROI` + existing calibration formula recomputed inside the new ROI.
  - **Config C (`C_RobustCal_Only`):** Existing production ROI + robust calibration.
  - **Config D (`D_Combined`):** New `detectEdgeConnectedROI` + robust calibration.
- **Additional Controls:** Unchanged `Baseline` (`A_Original`) + ROI-only `Baseline` (`B_ROI_Only`), plus two DoG ROI-split controls separating calibration-time ROI (`improved_Ctrl_calNew`) from detection-time ROI (`improved_Ctrl_detNew`).
- **No Unintended Stacking:** Each configuration applies exactly one ROI policy (replacing, never stacking, internal and external ROIs).

---

## 4. New ROI Algorithm (`detectEdgeConnectedROI.m`)

1. **Row-Band Partitioning:** Splits image height `H` into `8` equal horizontal bands (adapts safely if `H < 8`).
2. **Column-Wise Band Features:** Within each band, computes column `mean`, column `std`, horizontal gradient `|I(r, x+1) − I(r, x)|`, and vertical gradient `|I(r+1, x) − I(r, x)|`, each smoothed along columns with a 17-pixel moving average (`movmean(..., 17, 2, 'Endpoints', 'shrink')`).
3. **Interior Core Reference:** Uses the median of each feature across interior columns `[0.45W, 0.85W]` (immune to localized interior defects and valid for nonstandard widths such as `W = 3796`).
4. **Band-Level Margin Criteria:**
   - *Confirmed Non-Fabric Background (`isBgBand`):* Near-flat intensity (`std < 0.20 * refStd`) **or** markedly reduced 2D weave gradient (`hGrad < 0.30 * refHGrad` AND `vGrad < 0.55 * refVGrad`). This captures both blank white margins (fabrics `00, 01, 02, 03, 05`) and streaked non-fabric backgrounds (fabrics `04, 06`) without flagging naturally vignetted fabric near the right edge.
   - *Sharp Boundary Transition (`isTransBand`):* `std > 1.65 * refStd`, `hGrad > 1.35 * refHGrad`, or `|mean − refMean| > max(0.07, 4.0 * 1.4826 * MAD_mean)`.
5. **Supermajority Agreement:** Requires at least `6 of 8` row bands to agree at column `x`.
6. **Strict Edge-Connectivity Walk:** Only starts trimming from column `1` (or column `W`) if confirmed background (`isBgCol`) appears within the outer `16` columns. Walks inward across `isBgCol | isMarginCol` and stops at the first sustained run of `32` consecutive normal fabric columns, adding a `24` px transition buffer (`3 × σ_outer` for DoG `σ = 8`).
7. **Conservative Fallbacks:** Never trims if no background starts at the edge, if the interior core is uniform, if a single-side trim exceeds `35%` of width, or if combined left+right trim exceeds `50%` of width.

---

## 5. Mathematical Calibration Rules (`calibrateStep1.m`)

Let `S_j` denote the valid in-ROI samples from normal calibration image `j ∈ {1, ..., 8}` of fabric `f`.
- **Improved DoG (`σ = [2, 8]`):**
  - *Original:* Pool all in-ROI pixels across the 8 normal images and take the `0.9999` quantile.
  - *Robust:* Compute per-image `q_j = quantile(S_j, 0.9999)` for each normal image `j = 1..8`, then:
    `threshold = median(q) + 1.5 * max(1.4826 * median(|q − median(q)|), 1e-4)`.
- **Gabor (12 channels, `k = 1..12`):**
  - *Original:* Pooled population `mean_k` and `std_k` across all in-ROI pixels of the 8 normals; score = `sqrt(mean_k(((f_k − mean_k) / max(std_k, 1e-6))^2)) > 3`.
  - *Robust:* For each normal image `j`, compute per-channel `m_{j,k} = median(f_{j,k})` and `s_{j,k} = 1.4826 * MAD(f_{j,k})`, then aggregate across the 8 images via `location_k = median_j(m_{j,k})` and `scale_k = max(median_j(s_{j,k}), 1e-6)`. *Statistical note:* Because non-negative Gabor magnitudes are right-skewed, `1.4826 * MAD` is systematically smaller than population `std`, making the fixed `z-RMS > 3` threshold effectively looser under robust calibration.
- **GLCM (`32×32` window, stride `8`, 4 features):**
  - *Window Acceptance Rule:* Using `integralImage(double(~roi))`, a `32×32` window is accepted for calibration and detection **iff 100% of its pixels lie inside `roi`** (`excludedCount == 0`).
  - *Original:* Pooled `mean` and population `std` over accepted windows.
  - *Robust:* Per-image `median` and `1.4826 * MAD` over accepted windows, aggregated via `median` across images with explicit scale floor `1e-4`. As with Gabor, tighter MAD scales make fixed `z-RMS > 3` more sensitive (more hits, more false alarms).

---

## 6. Evaluation Formulas (`evaluateMetricsStep1.m`)

All primary metrics compare full-image prediction masks against full-image canonical ground truth (excluded GT pixels always count as FN):
- **Pixel Metrics (pooled micro over all `91` images; macro over `63` defectives):**
  `Precision = TP / (TP + FP)`, `Recall = TP / (TP + FN)`, `F1 = 2TP / (2TP + FP + FN)`, `IoU = TP / (TP + FP + FN)`. Undefined `0/0` evaluates to `NaN` (matching `src/evaluateMetrics.m`).
- **Effective ROI Safety:** `retainedGtPx = nnz(gt & effectiveROI)`, `excludedGtPx = nnz(gt & ~effectiveROI)`, `gtCoveragePct = 100 * retainedGtPx / gtPx`. Tracks affected images, partially excluded GT components, completely erased images (`retainedGtPx == 0`), and completely erased GT components.
- **One-to-One Region Matching (IoU ≥ 0.10):** Extracts 8-connected components of `pred` and `gt`, computes the pairwise component IoU matrix, and greedily pairs the highest-IoU unmatched `(pred, gt)` pair while `IoU ≥ 0.10`. Each predicted component can match at most one GT component. `RegionRecall_1to1 = matched / 76`, `UnmatchedPred = numPredComponents − matched`. Legacy 1-px overlap is retained separately for historical comparison.
- **Area Error (over `63` defectives):** `signedError = predPx − gtPx`, `absError = |predPx − gtPx|`, `MAE = mean(absError)`, `MedianAE = median(absError)`, `within25Pct = (absError ≤ 0.25 * gtPx)`.
- **Normal Alarms:** Count and rate of normal validation images (`/28`) with `predictedPx > 0`, plus normal FP pixel percentage.
- **Spatial FP Diagnostics:** FP counts and normalized rates inside columns `1..512`, outside `512`, and inside the 48-px diagnostic selvage strip immediately adjacent to detected ROI cuts.

---

## 7. Summary of Actual Results (`dev` 56/91)

### Step 0 Reproduction
All four production detectors reproduced archived audit values with **0.0000 F1 difference** (`Baseline 0.0300`, `Gabor 0.0059`, `GLCM 0.0000`, `Improved 0.0844`; `Improved` internal v2 lost `1,971` GT pixels).

### Step 1A ROI Safety (`results/metrics/step1_roi_ablation/roi_safety.csv`)
| ROI Policy | Mean ROI Area % | Excluded GT px | GT Coverage % | Affected Def. Imgs | Erased Imgs | Erased GT Comps |
|---|---:|---:|---:|---:|---:|---:|
| `FullImage` | 100.00% | 0 | 100.00% | 0 | **0** | **0** |
| `ROI_v1_detectFabricROI` | 89.98% | 0 | 100.00% | 0 | **0** | **0** |
| `ROI_v2_detectFabricROIv2` | 89.08% | 1,971 | 97.65% | 1 | **0** | **0** |
| `ROI_A_AuditReference` | 78.40% | 6,602 | 92.11% | 11 | **5** | **7** |
| `ROI_New_EdgeConnected` | 84.25% | 3,556 | 95.75% | 4 | **0** | **0** |
| `ROI_New_EdgeConnected_GLCMWindows` | 84.16% | 4,011 | 95.21% | 4 | **0** | **0** |

All 4 partially affected images under `ROI_New_EdgeConnected` are wide Fabric `03` broken picks (`0072`, `0073`, `0075`, `0102`, retaining `89.0%–99.4%` of GT). All 5 defects completely erased by `ROI A` (`0030_019_02`, `0062_022_00`, `0091_030_01`, `0092_030_01`, `0094_027_05`) retain **100%** of their GT pixels.

### Step 1C Controlled Ablation Highlights (`results/metrics/step1_roi_ablation/ablation_summary.csv`)
- **Improved DoG 2/8:**
  - `A_Original`: `F1=0.0844`, `Hit1=20/63`, `IoU≥0.10=12`, `IoU≥0.50=2`, `Reg1to1=21/76`, `Alarm=4/28`, `MAE=2,010`, `MedAE=301`.
  - `B_ROI_Only`: `F1=0.1140`, `Hit1=45/63`, `IoU≥0.10=30`, `IoU≥0.50=8`, `Reg1to1=39/76`, `Alarm=1/28`, `MAE=2,421`, `MedAE=204`.
  - `C_RobustCal_Only`: `F1=0.0777`, `Hit1=21/63`, `IoU≥0.10=13`, `IoU≥0.50=3`, `Alarm=5/28` (*negative finding:* robust calibration alone cannot rescue a systematically contaminated ROI).
  - `D_Combined`: `F1=0.1209`, `Hit1=42/63`, `IoU≥0.10=31`, `IoU≥0.50=8`, `Reg1to1=39/76`, `Alarm=2/28`, `MAE=2,187`, `MedAE=200`, `within ±25%=4/63`.
  - *Calibration-vs-Detection Controls:* `Ctrl_calNew` lifts hits `20→45` but floods alarms (`15/28`); `Ctrl_detNew` drops alarms `4→1` but stays stuck at `20/63` hits. Both stages require clean ROI.
- **GLCM:** Clean ROI (`B_ROI_Only`) rescues GLCM from `0/63` (`F1=0.0000`) to `27/63` (`F1=0.0105`, alarms `16→11/28`), confirming border-inflated `texture.std` caused the 0-TP collapse; however, `32×32` block painting still yields `0` images at `IoU≥0.10` and `MAE=80,804`.
- **Gabor:** Clean ROI (`B_ROI_Only`) only marginally improves F1 (`0.0059→0.0066`) and alarms (`28→25/28`), confirming Gabor's primary failure is per-image illumination/contrast drift outside the border (to be addressed in Step 3).
- **Baseline:** Adding `ROI_New_EdgeConnected` doubles F1 (`0.0300→0.0603`), lifts `IoU≥0.10` from `0→22/63` (`IoU≥0.50`: `0→5/63`), and cuts normal alarms from `28→15/28`.

### Key Failed / Negative Findings & Limitations
1. **Fabric `01` defective left margins:** The 7 defective images of Fabric `01` contain banded/textured left margins that do not trigger the conservative low-weave background seed at columns `1..16`, leaving `leftCut = 0` and accounting for `47,428 / 47,561 (99.7%)` of remaining first-512 FPs in `improved_B_newROI`.
2. **Postprocessing erasures (Step 2 target):** Under `improved_B_newROI`, all `10/10` small (`<20 px`) defects plus `0094_027_05` (`rawTP=26`) and `0092_030_01` (`rawTP=14`) cross the raw threshold, but `6` of them (`0030`, `0032`, `0033`, `0109`, `0094`, `0092`) are wiped to `0` TP by fixed `imopen(disk,1)` + `bwareaopen(20)`.
3. **Large texture-disruption defects (`010` / `0102_010_03`):** DoG `2/8` still responds weakly inside wide broken-pick wedges (`15/30,545` TP on `0102_010_03`), capping micro recall at `0.128`.
4. **Robust MAD on skewed Gabor/GLCM features:** Tighter MAD scales combined with fixed `z > 3` increased false alarms in `gabor_C/D` and `glcm_C/D`.

---

## 8. Reproduction Commands

From the repository root in MATLAB R2026b (Image Processing Toolbox):

```matlab
% 1. Run isolated synthetic unit & regression tests (no real data required)
addpath('experiments/step1_roi_ablation');
testStep1Synthetic;

% 2. Run static code checks (expected: 0 messages across all Step 1 files)
files = dir('experiments/step1_roi_ablation/*.m');
for k = 1:numel(files)
    disp([files(k).name ': ' num2str(numel(checkcode(fullfile(files(k).folder, files(k).name))))]);
end

% 3. Run Step 0 reproduction and Step 1 controlled ablation on dev split (56/91)
summary = runStep1Ablation(true);
```

---

## 9. Important MATLAB Built-in Functions Explained

| Function | Purpose | Inputs | Outputs | Why Used Here | Small Example | Limitations |
|---|---|---|---|---|---|---|
| `movmean` | 1D/ND moving average filter | `(A, k, dim, 'Endpoints', 'shrink')` | Smoothed array of same size | Suppresses single-yarn periodic ripples in column statistics while preserving macro margin transitions | `y = movmean(x, 17, 2, 'Endpoints', 'shrink');` | Smooths sharp boundaries over `~k/2` pixels; requires care near true edges |
| `diff` | Finite differences along an axis | `(A, n, dim)` | Array shortened by `n` along `dim` | Fast, explicit horizontal (`dim=2`) and vertical (`dim=1`) gradient proxy to distinguish woven texture from flat/streaked margins | `hGrad = mean(abs(diff(B, 1, 2)), 1);` | Output has `W-1` columns; last column must be padded cleanly; sensitive to high-frequency noise if unsmoothed |
| `median` | Sample median (50th percentile) | `(A, dim)` | Robust central value | Estimates interior fabric reference and robust calibration centers with a 50% breakdown point against outliers | `m = median(vals);` | Computationally heavier than `mean` on huge arrays; ignores tail shape |
| `imgaussfilt` | 2D Gaussian smoothing filter | `(I, sigma, 'Padding', mode)` | Filtered image of same size | Implements DoG band-pass response `|G_2∗I − G_8∗I|` cleanly | `g = imgaussfilt(J, 2, 'Padding', 'symmetric');` | Border padding can leak strong edge contrast inward by `~3σ` if margins are not excluded first |
| `integralImage` | 2D summed-area table | `(double(~roi))` | `(H+1)×(W+1)` cumulative sum matrix | Counts excluded pixels inside every `32×32` GLCM window in `O(1)` time per window | `ii = integralImage(double(~roi)); cnt = ii(r+w,c+w)-ii(r,c+w)-ii(r+w,c)+ii(r,c);` | Uses 1-based offset by `+1` in indices; requires floating-point/double accumulation to avoid integer overflow |
| `bwconncomp` | 8-connected foreground component labeling | `(mask, 8)` | Struct (`NumObjects`, `PixelIdxList`) | Separates individual defect regions for 1-to-1 region matching and component-level ROI safety checks | `cc = bwconncomp(gt, 8);` | Sensitive to 1-pixel bridges or gaps; morphological opening/closing changes component counts |
| `labelmatrix` | Convert `bwconncomp` to dense integer label image | `(cc)` | `H×W` integer array (`0` = bg, `1..N` = IDs) | Enables fast vectorized intersection lookups during pairwise 1-to-1 IoU matching | `L = labelmatrix(predCC);` | Requires contiguous memory for the full image size |

---

## 10. Technical Study Notes (Beginner-Friendly Concepts)

- **Row-Band Consensus:** Splitting the `256`-row strip into `8` horizontal slices (`32` rows each) and requiring at least `6` slices to agree before flagging a column as margin. A genuine background strip spans all `8` bands from top to bottom, whereas a localized knot or nep affects only `1–2` bands and cannot trigger cropping.
- **Edge Connectivity:** Walking strictly inward from column `1` (or column `W`) and stopping as soon as normal fabric starts. Unlike scanning an arbitrary left percentage, edge connectivity prevents the ROI from jumping over real fabric to erase interior defects.
- **Median vs. Mean:** The mean is pulled heavily by a single extreme value (e.g., a bright border edge in one calibration scan). The median is the middle sorted value and stays stable even if up to half the values are outliers.
- **MAD (Median Absolute Deviation):** A robust measure of spread defined as `MAD = median(|x − median(x)|)`. Multiplying by `1.4826` makes it match the standard deviation `σ` for Gaussian data, while remaining unaffected by isolated spikes. Always pair it with a small positive floor (e.g., `1e-4`) so constant signals never cause division by zero.
- **Quantile Calibration:** Setting the anomaly threshold to a high percentile (e.g., `99.99%`) of normal-fabric scores so that at most `0.01%` of normal pixels exceed it. If non-fabric borders leak into the normal pool, the upper tail spikes and blinds the detector.
- **ROI Safety:** Measuring how much true defect annotation falls outside the active ROI—checked against **unmasked full-image ground truth**. Both pixel coverage (`%` retained) and zero completely erased defects/components must be verified.
- **Micro vs. Macro Evaluation:** **Micro** metrics pool every TP/FP/FN pixel across all `91` images before computing F1/IoU; one giant defect (`0102_010_03`, `36.5%` of all GT pixels) dominates micro recall. **Macro** metrics compute F1/IoU per defective image first and average across the `63` defectives, giving every defect equal weight.
- **One-to-One Region Matching:** Prevents a single oversized false-positive blob from claiming credit for hitting multiple separate defects. Each predicted component may match at most one GT component, and only if their component IoU reaches `≥ 0.10`.
- **Area Estimation Error:** `Predicted Area − GT Area`. A small numerical area error does *not* prove good localization (a false alarm of `200` px in the wrong place has `0` error for a `200` px defect), so area metrics must always be read alongside IoU.
- **Controlled Ablation Experiment:** Changing **one factor at a time** (here: ROI only [B], Calibration only [C], Both [D], plus calibration-ROI vs. detection-ROI controls) while keeping preprocessing, features, and postprocessing identical, so every gain or failure has a clear cause.

---

## 11. External References & Coding Assistance

- **Dataset:** Silvestre-Blanes, J. et al. (2019). *A Public Fabric Database for Defect Detection Methods and Results*. AUTEX Research Journal, 19(4), 363–374.
- **Classical Texture Methods:** Haralick, R. M. et al. (1973), IEEE TSMC (GLCM); MathWorks Image Processing Toolbox documentation (`imgaussfilt`, `imgaborfilt`, `integralImage`, `bwconncomp`, `movmean`).
- **AI Assistance Disclosure:** All isolated scripts, synthetic tests, diagnostic visualizers, and study notes in `experiments/step1_roi_ablation/` were implemented and executed with AI coding assistance (Antigravity / Gemini) under the team's Step 0–1 protocol, using only the verified `dev` split and preserving all existing production and audit files untouched.
