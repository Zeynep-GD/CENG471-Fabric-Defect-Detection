# Step 2 — Confidence-Aware Postprocessing and Small Defect Recovery

**Project:** CENG471 ID17 — Fabric Defect Detection and Area Analysis Using Classical Image Processing Techniques  
**Scope:** Isolated Step 2 controlled postprocessing experiments (`E00`–`E06`) keeping the Step 1 DoG `[2, 8]` detector, edge-connected ROI, and saved Step 1 Configuration B and D references strictly frozen.  
**Data Split:** Verified seed-42 `dev` split (`56` normal calibration, `91` evaluation = `28` normal + `63` defective, `76` GT components, `83,711` GT pixels; `97` held-out `test` images remain strictly closed).

---

## 1. Why Existing Postprocessing Loses Genuine Defects

The production `src/postprocessMask.m` pipeline applies three fixed operations sequentially:
1. `imopen(mask, strel('disk', 1, 0))` — morphological opening with a 3×3 diamond (radius 1).
2. `imclose(mask, strel('disk', 2, 0))` — morphological closing with a 5×5 disk (radius 2).
3. `bwareaopen(mask, 20, 8)` — hard removal of all 8-connected components smaller than 20 pixels.

Stage-by-stage E00 diagnostics (`results/metrics/step2_postprocessing/postprocessing_stage_losses.csv`) proved the exact failure mechanism on Configuration B (`improved_B_newROI`) and Configuration D (`improved_D_combined`):
- **Before postprocessing (`S > T`):** **59 of 63** defective images—including **10/10** small (`<20 px`) defects—already have positive true-positive pixels (`11,823` raw TP on B; `11,296` raw TP on D).
- **After `imopen(disk, 1)`:** Hit count remains `59/63`, but opening erodes **`874` TP pixels** on B (`758` on D), shrinking borderline compact blobs (`0033_019_02`: `21 px` → `<20 px`) and severing fragmented/thin detections (`0094_027_05`: `26 → 16` TP; `0002_002_00`: `86 → 60` TP; `0102_010_03`: `61 → 30` TP).
- **After `imclose(disk, 2)`:** Recovers `+491` TP pixels on B (`+479` on D) at the cost of **`+8,612` extra FP pixels** on B (`+7,832` on D)—inflating halos around bright defects like `0016_006_02`.
- **After `bwareaopen(20)`:** Erases **14 previously detected defective images** on B (`59 → 45/63`) and **17** on D (`59 → 42/63`), including all 6 targeted watchlist cases (`0030_019_02`, `0032_019_02`, `0033_019_02`, `0109_025_03`, `0094_027_05`, `0092_030_01`).

---

## 2. Fixed Settings & Experimental Hypotheses

**Strictly Frozen:** `preprocessImage` (`σ = 0.8`), `detectEdgeConnectedROI` (Step 1 defaults, `3,556` excluded GT px, **0 erased images**, **0 erased components**), DoG scales `[2, 8]`, and saved Step 1 calibration references `improved_B` (pooled `q = 0.9999`) and `improved_D` (robust `median + 1.5*MAD` of per-image `q = 0.9999`). Score maps are computed once per image (`3.44 s` total for 91 images) and reused identically across all candidates.

**Experiments Executed:**
- **E00:** Exact reproduction of Step 1 B and D + 5-stage loss accounting.
- **E01 (Opening):** `openingRadiusPx ∈ {1, 0}` (`closing = 2, minArea = 20`).
- **E02 (Min Area):** `minAreaPx ∈ {0, 5, 10, 20}` × `opening ∈ {1, 0}` (`closing = 2`).
- **E03 (Closing):** `closingRadiusPx ∈ {0, 1, 2}` on two promising pairs: `(open=1, minArea=10)` and `(open=0, minArea=20)`.
- **E04 (Hysteresis):** `imreconstruct(highMask, lowMask, 8)` strictly inside `effectiveROI` (`high/low` multipliers: `H1 1.00/0.90`, `H2 1.00/0.80`, `H3 1.00/0.65`, `H4 1.15/0.80`, `H5 1.25/0.85`), isolated with original morphology (`open=1, close=2, minArea=20`).
- **E05 (Confidence-Aware & Shape Control):** Explicit 8-connected component retention keeping a component if `area >= 20` **OR** (`area >= smallMinArea` AND `peakRatio >= strongPeakRatio` AND `meanRatio >= minMeanRatio`), tested across a small documented set (`C1–C8`) plus one limited elongated-shape control (`C9`).
- **E06 (Combined Shortlist on B & D):** Evaluates `P0` (original), `P1` (best simple morphology), `P2` (best hysteresis), `P3` (best confidence filter), `P4` (`P2 + P3`), and `P4b` (`H5 1.25/0.85, open=0, close=2, minArea=20`) on **both Configuration B and Configuration D**.

---

## 3. Mathematical Formulas

Let $S(x, y)$ be the frozen DoG `[2, 8]` score map, $T > 0$ the fabric's calibrated threshold, and $R(x, y)$ the binary `effectiveROI`:

1. **Hysteresis Reconstruction (`E04`):**
   $$M_{\text{high}} = (S \ge \alpha_H T) \land R, \quad M_{\text{low}} = (S \ge \alpha_L T) \land R, \quad \alpha_L \le \alpha_H$$
   $$M_{\text{grown}} = \text{imreconstruct}_8(M_{\text{high}}, M_{\text{low}}) \land R$$
2. **Component Relative Confidence (`E05`):** For each 8-connected component $C_i$ with pixel set $\Omega_i$ and safe threshold $T_{\text{safe}} = \max(T, 10^{-12})$:
   $$A_i = |\Omega_i|, \quad r_{\text{peak}}(C_i) = \frac{\max_{(x,y)\in\Omega_i} S(x,y)}{T_{\text{safe}}}, \quad r_{\text{mean}}(C_i) = \frac{\text{mean}_{(x,y)\in\Omega_i} S(x,y)}{T_{\text{safe}}}$$
   Note: $r_{\text{peak}}$ and $r_{\text{mean}}$ are **relative anomaly-strength ratios**, not calibrated probabilities.
3. **Retention Policy (`E05`):** Retain $C_i$ iff $(A_i \ge A_{\text{std}})$ or $(A_i \ge A_{\text{small}} \land r_{\text{peak}} \ge \rho_{\text{peak}} \land r_{\text{mean}} \ge \rho_{\text{mean}})$.
4. **Pre-Documented Multi-Criteria Selection Score (`E06`):** Balances `IoU ≥ 0.10`, `IoU ≥ 0.50`, `macro IoU`, 1-to-1 `region recall` (at component `IoU ≥ 0.10`), `micro F1`, small-defect recovery, and penalizes normal alarms (`≤ 3/28` preferred) and unmatched predicted components.

---

## 4. Actual Experimental Results (`dev` 56/91)

### Key Shortlisted Candidates (`results/metrics/step2_postprocessing/selected_configurations.csv`)

| Config | Base | Overlap /63 | IoU ≥0.10 | IoU ≥0.50 | Reg 1-1 /76 | Micro F1 | Macro F1 | Macro IoU | Norm Alarms /28 | MAE / MedAE (px) | ±25% /63 | Small `<20` /10 |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `B_P0_Original` | B | 45 | 30 | 8 | 39 | 0.1140 | 0.244 | 0.170 | **1** | 2421 / 204 | 3 | 6 |
| `D_P0_Original` | D | 42 | 31 | 8 | 39 | 0.1209 | 0.243 | 0.170 | **2** | 2187 / 200 | 4 | 6 |
| `B_E03_Open0_Close0_Min20` (P1) | B | 47 | 32 | 8 | 42 | 0.1112 | 0.261 | 0.182 | **3** | 2381 / 196 | 4 | 7 |
| **`D_P1_E03_Open0_Close0_Min20`** (Rec.) | **D** | **44** | **31** | **10** | **41** | **0.1183** | **0.257** | **0.180** | **2** | **2142 / 198** | **3** | **7** |
| `B_E04_H1_100_090` (P2) | B | 52 | 32 | 7 | 46 | 0.0937 | 0.274 | 0.190 | 6 | 3305 / 177 | 7 | 8 |
| `D_P2_E04_H1_100_090` (P2) | D | 49 | 34 | 8 | 43 | 0.1009 | 0.267 | 0.186 | 4 | 2913 / 190 | 7 | 8 |
| `B_E05_C8_Open1_S10_P135_M118` (P3) | B | 49 | 33 | 8 | 43 | 0.1141 | 0.274 | 0.191 | 6 | 2439 / 204 | 6 | 8 |
| `D_P3_E05_C8_Open1_S10_P135_M118` (P3) | D | 46 | 33 | 8 | 42 | **0.1212** | 0.267 | 0.186 | 5 | 2197 / 200 | 7 | 8 |
| `B_P4b_HystNoOpen` (`1.25/0.85, O0, C2`) | B | **53** | **36** | 7 | **46** | 0.1021 | **0.290** | **0.201** | 7 | 3039 / 176 | 6 | **10** |
| **`D_P4b_HystNoOpen`** (High-Recall Alt.) | **D** | **50** | **36** | **8** | **45** | **0.1101** | **0.282** | **0.195** | **4** | **2679 / 182** | **5** | **9** |

### Selection Rationale & Honest Trade-Off Analysis
1. **Why raw `(area, peakRatio)` overlaps between small defects and normal texture noise:** Under single-scale DoG `[2, 8]` at `q = 0.9999`, normal validation images routinely contain `6–16 px` texture-noise components reaching `peakRatio = 1.35–1.77`, which directly overlaps the six lost genuine defects (`12–21 px`, `peakRatio = 1.24–1.59`). Consequently, **no pure postprocessing rule on single-scale DoG `[2, 8]` can recover all 6 lost defects while keeping normal alarms at `1–2/28`**.
2. **Recommended Conservative Winner (`D_P1_E03_Open0_Close0_Min20` — `open=0, close=0, minArea=20` on Config D):** Simplest possible postprocessing (`2.09 ms/image`), **zero additional normal alarms (`2/28`)**, lifts `IoU ≥ 0.50` from **`8 → 10/63`**, lifts Macro F1 (`0.243 → 0.257`), Macro IoU (`0.170 → 0.180`), 1-to-1 matched regions (`39 → 41/76`), cuts `0016_006_02` FP by `1,272 px` (`IoU 0.245 → 0.273`), lowers Area MAE (`2187 → 2142`) and MedAE (`200 → 198`), and recovers `0033_019_02` at **`IoU = 0.545`**. On Config B, the identical rule (`B_E03_Open0_Close0_Min20`) also meets `≤ 3/28` alarms (`3/28`) while improving `IoU ≥ 0.10` (`30 → 32`) and matched regions (`39 → 42/76`).
3. **Strongest High-Recall Nondominated Alternative (`D_P4b_HystNoOpen` — `1.25/0.85` hysteresis, `open=0, close=2, minArea=20`):** Recovers `9/10` small defects (`10/10` on Config B), jumps `IoU ≥ 0.10` from `31 → 36/63`, `Reg1to1` from `39 → 45/76`, `Macro IoU` to `0.195`, and drops `MedAE` to `182 px` at `4/28` normal alarms (just 1 above the `3/28` goal).
4. **Failed / Rejected Experiments:**
   - Fixed `minArea = 0` or `5` (`E02`): explodes normal alarms to `22–28/28`.
   - Aggressive hysteresis `H3 (1.00/0.65)`: floods normal alarms (`25/28`), collapses micro F1 (`0.0509`), and balloons `MedAE` (`727 px`).
   - Shape-aware control (`E05_C9`): added a normal alarm (`4/28`) with zero localization gain over simple `Open0_Close0_Min20` (`3/28`) — omitted.
   - `P4_Combined` (`H1 + C8`): stacked hysteresis growth with small-component retention, raising normal alarms to `10/28` (B) / `7/28` (D) without improving IoU.

---

## 5. Reproduction Commands & Runtime

From the repository root in MATLAB R2026b:
```matlab
addpath('experiments/step2_postprocessing');
testStep2Synthetic;          % 18 synthetic unit & regression tests
summary = runStep2Ablation(true); % Reproduces E00-E06, 11 CSVs, 11 figures
```
- **Runtime:** Frozen DoG + ROI precomputation = `3.44 s` for 91 images (`37.8 ms/image`). Pure Step 2 postprocessing = **`2.09–2.27 ms/image`** for `P1` (`Open0_Close0_Min20`), **`4.0–4.1 ms/image`** for `P0`/`P3`, and **`9.7–15.0 ms/image`** for hysteresis (`P2`/`P4b`).

---

## 6. Important MATLAB Built-in Functions Explained

| Function | Purpose | Inputs | Outputs | Why Used Here | Small Example | Limitations |
|---|---|---|---|---|---|---|
| `imopen` | Morphological erosion then dilation | `(BW, SE)` | Logical mask | Tests whether disk opening suppresses single-pixel noise or erodes thin/small defects | `m = imopen(raw, strel('disk', 1, 0));` | Removes any feature narrower than the structuring element (e.g., 1-px broken ends) |
| `imclose` | Morphological dilation then erosion | `(BW, SE)` | Logical mask | Tests reconnecting fragmented defects and filling internal gaps | `m = imclose(m, strel('disk', 2, 0));` | Can merge nearby FP clusters and expand existing DoG halos (`0016_006_02`) |
| `strel` | Construct morphological structuring element | `('disk', R, 0)` | `strel` object | Builds exact discrete disk neighborhoods (`N=0` disables line approximation) | `se = strel('disk', 1, 0);` | Isotropic disks do not match elongated linear yarn defects |
| `bwareaopen` | Remove connected components below pixel area | `(BW, P, conn)` | Logical mask | Baseline fixed area filter (`P = 20, conn = 8`) in E00 verification | `m = bwareaopen(bw, 20, 8);` | Blind to anomaly strength; deletes genuine small defects with area `< P` |
| `bwconncomp` | Find 8-connected foreground regions | `(BW, 8)` | Struct (`NumObjects`, `PixelIdxList`) | Explicitly inspects each component's area, peak score, and mean score | `cc = bwconncomp(bw, 8);` | Does not directly compute geometry or intensity stats without indexing |
| `regionprops` | Measure geometric properties of regions | `(cc, 'Area', 'BoundingBox')` | Struct array | Reused via `analyzeDefects.m` for bounding boxes and area summaries | `rp = regionprops(cc, 'Area');` | Extra overhead if only pixel count `numel(pix)` is needed |
| `imreconstruct` | Morphological geodesic reconstruction | `(marker, mask, 8)` | Reconstructed logical/numeric array | Implements hysteresis thresholding: grows high-confidence seeds only within low-threshold support | `g = imreconstruct(hi, lo, 8);` | Marker must be `<= mask`; overly low support leaks into surrounding texture |
| `nnz` | Count nonzero array elements | `(A)` | Scalar integer | Counts TP, FP, FN, foreground area, and hysteresis-added pixels cleanly | `tp = nnz(pred & gt);` | Counts total pixels regardless of spatial connectivity |
| `max` | Maximum value of array elements | `(vals)` | Scalar maximum | Computes component peak anomaly score `max(score(pix))` for confidence ratio | `pR = max(score(pix)) / thr;` | Sensitive to a single outlier pixel inside a noisy component |
| `mean` | Arithmetic average of elements | `(vals)` | Scalar mean | Secondary component confidence statistic `mean(score(pix)) / thr` to check sustained strength | `mR = mean(score(pix)) / thr;` | Diluted when a component includes weak halo pixels around a sharp core |

---

## 7. Beginner-Friendly Study Notes (Presentation Q&A Guide)

- **Erosion and Dilation:** *Erosion* shrinks white regions by keeping a pixel only if the structuring element fits completely inside the foreground; *dilation* grows white regions wherever the structuring element touches foreground.
- **Opening vs. Closing:** *Opening* (erosion → dilation) removes small bright specks and thin bridges while roughly preserving large object size. *Closing* (dilation → erosion) fills tiny dark holes and reconnects narrow gaps, but can fuse nearby false alarms.
- **Structuring Elements (`strel`):** The small geometric template (e.g., 3×3 diamond for `disk(1,0)` or 5×5 disk for `disk(2,0)`) slid over the binary mask during morphological operations.
- **Connected Components (`bwconncomp`, 8-connectivity):** Groups touching foreground pixels (sharing an edge or diagonal corner) into distinct defect objects so each object can be measured, filtered, and given a bounding box.
- **Hysteresis Thresholding:** Uses *two* thresholds: a strict high threshold ($T_{\text{high}}$) finds confident defect cores (seeds), and a lower threshold ($T_{\text{low}}$) captures weaker neighboring pixels **only if** they are connected to a valid seed.
- **Morphological Reconstruction (`imreconstruct`):** Repeatedly dilates the seed image (`marker`) constrained inside the support image (`mask`) until convergence—the exact mathematical tool that implements hysteresis cleanly in MATLAB.
- **Component-Level Anomaly Confidence:** Measures how strongly a connected blob exceeds the calibrated normal threshold (`peakScore / T`, `meanScore / T`) so compact, strong defects can be distinguished from weak noise—though it is a relative ratio, not a probability.
- **Raw vs. Cleaned Prediction Masks:** The *raw* mask is the immediate `score > T` output; the *cleaned* mask is the result after morphology and component filtering. Comparing them stage-by-stage proves whether a missed defect was invisible to the detector or accidentally erased during cleanup.
- **Recall–Precision–Area Trade-off:** Lowering thresholds or minimum area recovers more tiny defects (higher recall), but also admits normal texture speckles (more false alarms) and enlarges halos around bright yarns (worse IoU and area error).

---

## 8. Remaining Limitations & Next Stage (Step 3)

Step 2 confirmed that **postprocessing alone cannot resolve three detector-level bottlenecks** (appropriately deferred to Step 3):
1. **Overlap between small defects and single-scale DoG `[2, 8]` normal speckles:** Improving the underlying anomaly signal-to-noise ratio (multi-scale DoG / Fourier weave suppression / contrast-normalized Gabor) is required to separate tiny defects from normal texture without raising normal alarms.
2. **Detector-induced halo (`0016_006_02`):** Even in the raw threshold mask (`S > T`), `0016_006_02` already carries `9,120–10,395` FP pixels due to `σ = 8` DoG halo spread.
3. **Large texture-disruption defects (`010` / `0102_010_03`, `30,545` px) and Fabric `01` left margins:** Require texture-frequency/contrast-aware features in Step 3.

**External Sources & AI Assistance:** Classical morphology and geodesic reconstruction follow Gonzalez & Woods (*Digital Image Processing*) and MathWorks Image Processing Toolbox documentation (`imopen`, `imclose`, `imreconstruct`, `bwconncomp`). All isolated Step 2 code, tests, figures, and study notes were produced with AI coding assistance (Antigravity / Gemini) strictly on the verified `dev` split while keeping all production, Step 1, and held-out files untouched.
