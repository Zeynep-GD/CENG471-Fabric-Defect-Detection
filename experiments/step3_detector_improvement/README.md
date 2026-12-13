# Step 3 — Classical Detector Improvement and Fabric Texture Suppression

**Project:** CENG471 ID17 — Fabric Defect Detection and Area Analysis Using Classical Image Processing Techniques  
**Team:** Zeynep Gerçekdoğan & Duhan Demir  
**Scope:** Isolated Step 3 classical detector and texture-suppression experiments (`E00`–`E10`) built strictly on the verified seed-42 `dev` split (`56` normal calibration, `91` evaluation = `28` normal + `63` defective, `76` GT components, `83,711` GT pixels). The `97` held-out `test` images and all production (`src/`, `app/`, `config/`), Step 1, and Step 2 files remain completely untouched.

---

## 1. Motivation & Root-Cause Hypotheses

Step 2 proved that postprocessing alone cannot solve three detector-level bottlenecks of single-scale `DoG [2, 8]`:
1. **Small-defect vs. normal-speck overlap (Problem A):** Normal woven texture has periodic wavelengths of **`4.2–6.4 px`** across AFID fabrics `00–06`. Under single-scale `DoG [2, 8]`, tiny genuine defects (`10–18 px`) overlap in area and score ratio with normal texture specks.
2. **Detector-induced halo (Problem B):** In `0016_006_02` (`GT = 2,375 px`), subtracting a broad `σ = 8` Gaussian already introduces `9,120` raw FP pixels around the bright defect before postprocessing.
3. **Wide texture disruption (Problem C):** In large class-`010` broken-pick defects (`0102_010_03`, `30,545 px` = `36.5%` of all dev GT pixels), the periodic weave breaks down without creating a strong mean-intensity contrast throughout the interior, yielding `0` final TP under `Ref_D_P1`.
4. **Gabor broad false positives (Problem D):** Production Gabor produces `28/28` normal alarms and millions of FP pixels, particularly on Fabric `02` scans with frame-to-frame illumination/contrast or weave-angle drift.

---

## 2. Verified Academic Literature & Applicability

1. **Chan, C.-H., & Pang, G. K. H. (2000).** *Fabric Defect Detection by Fourier Analysis.* **IEEE Transactions on Industry Applications**, 36(5), 1267–1276.  
   *Core idea:* Defect-free woven fabrics exhibit sharp, concentrated peaks in the 2D spatial frequency spectrum corresponding to warp/weft periodicity; defects disrupt this periodicity and alter spectral energy. *Applicability:* Directly motivates learning fabric-specific dominant weave peaks from the `56` normal calibration scans (`00–06`) rather than assuming one universal frequency mask.
2. **Tsai, D.-M., & Hsieh, C.-Y. (1999).** *Automated surface inspection for directional textures.* **Image and Vision Computing**, 18(1), 49–62.  
   *Core idea:* Global 2D Fourier transform + selective suppression of dominant periodic line/directional texture frequencies + inverse FFT yields a residual image where uniform periodic texture vanishes and localized anomalies stand out. *Applicability:* Forms the classical foundation of our conjugate-symmetric Gaussian notch residual (`Step 3B`) and our separated periodic weave component (`Step 3C-2`).
3. **Tsai, D.-M., & Huang, T.-Y. (2003).** *Automated surface inspection for statistical textures.* **Image and Vision Computing**, 21(4), 307–323.  
   *Core idea:* Extends Fourier reconstruction principles to irregular/statistical textures, illustrating both the strength and the failure modes of frequency-domain reconstruction when texture periodicity varies.
4. **Silvestre-Blanes, J., Albero-Albero, T., Miralles, I., Pérez-Llorens, R., & Moreno, J. (2019).** *A public fabric database for defect detection methods and results.* **AUTEX Research Journal**, 19(4), 363–374. DOI: `10.2478/aut-2019-0035`.  
   *Core idea:* Defines the AITEX Fabric Image Database (`245` scans, `4096 × 256`, `7` fabrics, `12` defect categories with pixel-level masks—our verified `244`-image AFID benchmark after excluding the known corrupted file).
5. **MathWorks MATLAB & Image Processing Toolbox Documentation:** `imgaussfilt`, `fft2`, `fftshift`, `ifftshift`, `ifft2`, `conv2`, `imfilter`, `gabor`, `imgaborfilt`.

---

## 3. Implemented Classical Detectors & Mathematical Formulas

All detectors keep the Step 1 Edge-Connected ROI (`R`, `0` erased images, `0` erased components, `3,556` excluded GT px across 4 Fabric `03` scans) strictly frozen during E00–E10 and preserve exact input dimensions (including `256 × 3796`).

### 3A. Single-Scale & Multi-Scale DoG (`E01`, `E02`)
On retained ROI columns $J = I(:, c_{\min}:c_{\max})$ with `'symmetric'` padding:
$$S_{\sigma_1,\sigma_2}(x,y) = \left| G_{\sigma_1} * J - G_{\sigma_2} * J \right| \cdot R(x,y)$$
Tested pairs: `[0.7, 2]`, `[1, 3]`, `[2, 8]` (Original), `[4, 12]`, `[6, 18]`, plus a spatial-scale-matched `q = 1.0` calibration control `DoG_4_12_MaxCal`.  
Multi-scale fusion normalizes each scale by its independently calibrated fabric threshold $T_k$:
$$Z_k(x,y) = \frac{S_k(x,y)}{\max(T_k, 10^{-12})}, \qquad S_{\text{max}} = \max_k Z_k, \qquad S_{\text{rms}} = \sqrt{\frac{1}{K}\sum_{k=1}^K Z_k^2}$$
The fused score is then **recalibrated on the 56 normal calibration images** to account for multi-channel false-alarm opportunities.

### 3B. Classical 2D Fourier Weave Suppression (`E03`, `E04`)
1. **Fabric-Specific Normal PSD Learning (56 normals only):** Extract non-overlapping `256 × 256` ROI tiles per fabric `00–06`, subtract tile mean, accumulate $|\text{fftshift}(\text{fft2}(\text{patch}))|^2$, exclude low-frequency DC disk $r < 0.035\text{ cyc/px}$, and select top $K=8$ non-maximum-suppressed peaks $\{(f_{y,p}, f_{x,p})\}$ in the upper half-plane (in normalized cycles/pixel so the model maps identically to `4096` and `3796` widths).
2. **Mirror Padding & Conjugate-Symmetric Gaussian Notch Filter:** Subtract ROI mean, apply `32`-pixel symmetric reflection padding (eliminating wrap-around edge jumps *without* tapering boundary sensitivity), compute $F = \text{fftshift}(\text{fft2}(I_{\text{pad}}))$, and construct smooth Gaussian notches ($\sigma_f = 0.025$ cyc/px) plus slow-illumination high-pass ($\sigma_{\text{DC}} = 0.012$ cyc/px):
   $$H(f_y, f_x) = \left(1 - e^{-\frac{f_y^2+f_x^2}{2\sigma_{\text{DC}}^2}}\right)\prod_{p=1}^{K}\left(1 - \max\left(e^{-\frac{d_p^+(f)^2}{2\sigma_f^2}},\, e^{-\frac{d_p^-(f)^2}{2\sigma_f^2}}\right)\right)$$
   Discrete unshifted conjugate symmetry $H_u(u,v) = H_u(-u\bmod M, -v\bmod N)$ is enforced explicitly, guaranteeing real `ifft2` reconstruction (`maxImaginaryResidual < 1e-15`).
3. **Decomposition:** $R_{\text{fourier}} = \text{real}(\text{ifft2}(\text{ifftshift}(F \cdot H)))$ (cropped back to ROI); periodic weave component $I_{\text{periodic}} = \text{real}(\text{ifft2}(\text{ifftshift}(F \cdot (1 - H_{\text{weave}}))))$.  
   Evaluated scores: `F1` $|R_{\text{fourier}}|$, `F2` $|G_{1.0} * R_{\text{fourier}}|$, `F2b` $|G_{1.5} * R_{\text{fourier}}|$, `F3` $\text{DoG}_{[1,3]}(R_{\text{fourier}})$, and `F4` $\text{DoG}_{[2,8]}(R_{\text{fourier}})$.

### 3C. Directional & Regional Texture Disruption (`E05`, `E06`)
- **Directional Elongated Gaussian DoG (`E05`):** Horizontal $S_H = |G_{[0.8, 6]}*J - G_{[4, 6]}*J|$, Vertical $S_V = |G_{[6, 0.8]}*J - G_{[6, 4]}*J|$, and calibrated fusion $\max(S_H/T_H, S_V/T_V)$.
- **Regional Texture Disruption (`E06`):** Using separable zero-padded `conv2` strictly inside $R$ (ROI-normalized convolution so excluded margins contribute zero weight and `effectiveROI` loses zero extra GT pixels), compute local standard deviation of high-pass texture $I_{\text{hp}} = I - G_4 * I$ and local RMS energy of the **unsuppressed periodic weave** $I_{\text{periodic}}$ at windows $W \in \{16, 32, 64\}$. Both **increases and decreases** in texture energy are captured via two-sided deviation:
  $$S_{\text{reg}}(x,y) = \frac{|E(x,y) - m_{\text{ref}}|}{\max(s_{\text{ref}}, 10^{-4})} \quad \text{or image-normalized} \quad S_{\text{reg,norm}}(x,y) = \frac{|E(x,y) - \text{median}_{R}(E)|}{\max(\text{median}_{R}(E), 10^{-4})}$$

### 3D. Contrast-Normalized Gabor (`E07`)
Preserves the exact filter bank (`wavelengths = [4, 8, 16]`, `orientations = [0, 45, 90, 135]`, `SpatialFrequencyBandwidth = 1`, `SpatialAspectRatio = 0.5`). Evaluates one factor at a time:
1. `G1` Original Gabor (full-image ref, `σ=0.8`, `rms`, `T=3.0`, `[1,2,20]`).
2. `G2` P04-R Revised Gabor (fair 56/91: `detectFabricROI` v1, Gaussian OFF, `mean`, `T=5.0`, `[1,2,20]`).
3. `G3`/`G4` Step 1 ROI Gabor (`T=3.0` vs. robust `q=0.9999 + 1.5*MAD`).
4. `G5` Global Robust Contrast Normalization: $I_{\text{norm}} = (I - \text{med}_R) / \max(1.4826\,\text{MAD}_R,\, 0.02)$.
5. `G6`/`G7` Local Gaussian Contrast Normalization (`σ = 16`, ROI-normalized convolution, scale floor `0.02`, signed values preserved without clipping into `[0, 1]`, `rms` and `mean` aggregation).

### Calibration Rule
Every scalar Step 3 score (except fixed-threshold Gabor baselines) uses the same normal-only robust per-image upper-tail calibration across the 8 normal calibration scans of each fabric:
$$q_j = \text{quantile}(S_j(R_j),\, q), \qquad T_{\text{fabric}} = \text{median}(q) + 1.5 \cdot \max(1.4826 \cdot \text{MAD}(q),\, \epsilon_{\text{floor}})$$
Default $q = 0.9999$ ($\epsilon = 10^{-4}$ for intensity-scale maps, $0.02$ for normalized ratios, $0.05$ for Gabor Z-scores); spatial-scale-matched controls (`DoG_4_12_MaxCal`, `Reg_PeriodicEnergy_ImgNorm_W32_MaxCal`) use $q = 1.0$ (per-image maximum). Normalized scores $S/T$ are relative anomaly-strength ratios, **not** calibrated probabilities.

---

## 4. Measured Development Results (Seed-42 Dev: 56 Cal / 91 Eval)

### Primary Comparison Table (`results/metrics/step3_detector_improvement/experiment_summary.csv`)

| Method | Group | Overlap /63 | IoU ≥0.10 | IoU ≥0.50 | Reg 1-1 /76 | Micro F1 | Macro F1 | Macro IoU | Norm Alarms /28 | Small `<20` /10 | Area MAE / MedAE | ±25% /63 | ROI-Erased | Det ms/img |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| `Ref_D_P1` (`DoG [2,8]`, O0 C0 Min20) | E00 | 44 | 31 | **10** | 41 | 0.1183 | 0.257 | 0.180 | **2** | 7 | 2142 / 198 | 3 | 0 | 23.1 |
| `Ref_D_P4b` (`DoG [2,8]`, H 1.25/0.85) | E00 | 50 | 36 | 8 | 45 | 0.1101 | 0.282 | 0.195 | 4 | 9 | 2679 / 182 | 5 | 0 | 21.0 |
| `G1_Gabor_Original` | E00 | 18 | 1 | 0 | 7 | 0.0059 | 0.007 | 0.004 | 28 | 0 | 83462 / 6070 | 2 | 0 | 957.1 |
| `G2_Gabor_P04R_Revised` | E00 | 6 | 6 | 1 | 10 | 0.1191 | 0.053 | 0.037 | 8 | 0 | 1373 / 295 | 4 | 0 | 965.0 |
| `DoG_1_3` (raw fine DoG) | E01 | 6 | 6 | 1 | 13 | 0.1062 | 0.057 | 0.041 | 0 | 0 | 1184 / 86 | 6 | 0 | 16.4 |
| `DoG_4_12_MaxCal` (`q=1.0`) | E01 | 41 | 29 | 4 | 39 | 0.1044 | 0.212 | 0.143 | 2 | 4 | 2772 / 101 | 3 | 0 | 21.9 |
| `MS_DoG_1_3_plus_2_8_RMS` | E02 | 26 | 19 | 7 | 27 | **0.1406** | 0.172 | 0.123 | 0 | 3 | 1529 / 140 | 3 | 0 | 43.4 |
| `F2_Fourier_ResSmooth1` (`Min20`) | E03 | 26 | 22 | 6 | 30 | 0.1157 | 0.196 | 0.140 | **0** | 4 | **1489 / 116** | **8** | 0 | **8.8** |
| **`E09_F2_Fourier_ResSmooth1__Min10`** *(Simplest Single)* | E09 | 43 | 32 | 8 | 45 | 0.0987 | 0.251 | 0.175 | **3** | **9** | 1939 / 166 | 7 | 0 | **8.9** |
| `Dir_Fused_HV_DoG` | E05 | 25 | 12 | 1 | 18 | 0.0568 | 0.087 | 0.056 | 5 | 2 | 5046 / 301 | 6 | 0 | 45.0 |
| `Reg_PeriodicEnergy_ImgNorm_W32` | E06 | 17 | 4 | 0 | 12 | 0.0433 | 0.041 | 0.024 | 8 | 1 | 14281 / 2332 | 3 | 0 | 33.8 |
| `G6_Gabor_LocalContrastNorm` | E07 | 10 | 5 | 0 | 7 | 0.0055 | 0.028 | 0.017 | 11 | 1 | 59474 / 187 | 3 | 0 | 995.4 |
| **`E09_E08_F2_plus_DoG28_RMS__ConfC8`** *(Balanced Winner)* | E09 | 45 | 35 | 8 | 44 | **0.1258** | 0.290 | 0.203 | **3** | **9** | **1898** / 199 | **7** | **0** | 38.6 |
| **`E09_E08_F2_plus_DoG28_Max__ConfC8`** *(High-Sens. Alt.)* | E09 | 48 | **37** | **9** | 46 | 0.1159 | **0.298** | **0.209** | 4 | **9** | 2257 / 203 | 7 | **0** | 38.0 |
| `E09_E08_F2_plus_DoG28_RMS__Min10` *(Max-Recall Alt.)* | E09 | **51** | **37** | 7 | **50** | 0.1156 | 0.293 | 0.203 | 5 | **10** | 2143 / 205 | **8** | **0** | 40.4 |

### Key Scientific Takeaways & Selection Rationale
1. **Strongest Balanced Candidate (`E09_E08_F2_plus_DoG28_RMS__ConfC8`):** Combines just **two** classical cues—Fourier weave-suppressed residual (`F2`, `σ = 1`) and `DoG [2, 8]`—via recalibrated RMS agreement, paired with Step 2 confidence-aware filtering (`stdMin=20, smallMin=10, peak>=1.35, mean>=1.18`, `open=0, close=0`). At `3/28` normal alarms (meeting the `≤ 3/28` goal), it improves over `Ref_D_P1` across `IoU ≥ 0.10` (`31 → 35/63`), matched regions (`41 → 44/76`), Micro F1 (`0.1183 → 0.1258`), Macro F1 (`0.257 → 0.290`), Macro IoU (`0.180 → 0.203`), small defects (`7 → 9/10`, small Macro IoU `0.218 → 0.309`), `0016_006_02` IoU (`0.273 → 0.297`, `-541` FP), Area MAE (`2142 → 1898`), and `±25%` count (`3 → 7/63`). Across 5 dev seeds (`7, 19, 42, 71, 101`), it consistently outperforms `Ref_D_P1` in `IoU ≥ 0.10` (`35.2 ± 1.5` vs `30.4 ± 0.5`), Macro IoU (`0.206 ± 0.012` vs `0.174 ± 0.004`), Micro F1 (`0.1235 ± 0.0026` vs `0.1191 ± 0.0020`), and small-defect overlap (`9.2 ± 0.4` vs `5.8 ± 1.1`), with the honest trade-off of higher normal-alarm variance (`4.2 ± 3.0` vs `2.0 ± 1.0`).
2. **High-Sensitivity Alternative (`E09_E08_F2_plus_DoG28_Max__ConfC8`):** At the exact same `4/28` normal alarms as Step 2's `Ref_D_P4b`, it outperforms `D_P4b` on `IoU ≥ 0.10` (`37/63`), `IoU ≥ 0.50` (`9/63`), matched regions (`46/76`), Micro F1 (`0.1159`), Macro F1 (`0.298`), Macro IoU (`0.209`), Area MAE (`2257`), and `±25%` (`7/63`). (`RMS__Min10` reaches `10/10` small defects and `50/76` matched regions at `5/28` alarms.)
3. **Simplest Competitive Single Detector (`E09_F2_Fourier_ResSmooth1__Min10`):** Pure 2D Fourier notch residual + `σ = 1` smoothing + `minArea = 10` (`8.9 ms/image`, `3/28` alarms, `32/63 IoU ≥ 0.10`, `45/76` regions, `9/10` small defects, `7/63 ±25%`, `0016_006_02 IoU = 0.322`). Its conservative sibling `F2_Fourier_ResSmooth1` (`Min20`) achieves **`0.0 ± 0.0` normal alarms across all 5 seeds** and `0016_006_02 IoU = 0.397`.
4. **Honest Negative / Rejected Results:**
   - **Raw fine DoG (`[0.7, 2]`, `[1, 3]`):** Normal weave (`4.2–6.4 px`) inflates calibration thresholds, suppressing sensitivity to `6/63` overlap.
   - **Directional elongated DoG (`E05`):** Strong normal warp/weft responses and vertical margin artifacts cap performance at `IoU ≥ 0.10 = 12/63`, `Macro IoU = 0.056`.
   - **Regional texture disruption (`E06`):** `Reg_PeriodicEnergy_ImgNorm_W32` validated our physical hypothesis on `0102_010_03` (**`8,220` TP, `0` FP, `IoU = 0.269`** throughout the interior!), yet produced `902k` FP (`8/28` alarms) elsewhere and missed `0072/0073/0075/0105` (`0` TP). Rejected as a general detector; preserved as a documented diagnostic finding.
   - **Contrast-normalized Gabor (`E07`):** Global/local normalization cut `0010_006_02` FP by `22–42×` and lowered alarms (`28 → 11–13/28`), yet failed to eliminate weave-angle/frequency drift FPs on Fabric `02` (`0030/0068/0069`) and remained `~25×` slower (`~990 ms/img`) and far weaker (`IoU ≥ 0.10 = 5–6/63`). Preserved as a comparison baseline; further Gabor tuning stopped.

---

## 5. Reproduction Commands & Runtime

From the repository root in MATLAB R2026b:
```matlab
addpath('experiments/step3_detector_improvement');
testStep3Synthetic;                  % 17 synthetic unit & regression tests (~15 s)
out = runStep3Ablation(true);        % Runs E00-E10, writes 15 CSVs, shortlist .mat, 11 PNGs
```
- **Typical Detector Runtime:** `F2_Fourier_ResSmooth1` = `8.8 ms/img`; `DoG [2, 8]` = `21–23 ms/img`; `E08_F2_plus_DoG28_RMS` = `38–42 ms/img`; Gabor variants = `927–995 ms/img`.
- **Fourier Model Fit + Decomposition (all 147 dev images):** `~0.8–1.1 s`.

---

## 6. Important MATLAB Built-in Functions Explained

| Function | Purpose | Inputs | Outputs | Why Used Here | Small Example | Limitations |
|---|---|---|---|---|---|---|
| `imgaussfilt` | 2D Gaussian low-pass smoothing | `(I, sigma, 'Padding', mode)` | Smoothed 2D double array | Builds multi-scale DoG, directional elongated DoG, high-pass subtraction, and local Gaussian contrast statistics | `G = imgaussfilt(I, 2, 'Padding', 'symmetric');` | Broad `sigma` blurs sharp defect edges and creates intensity halos (`0016_006_02`) |
| `fft2` | 2D Fast Fourier Transform (spatial → frequency) | `(X)` or `(X, M, N)` | Complex `M×N` spectrum | Converts periodic fabric scans into spatial frequencies so warp/weft peaks separate from irregular defects | `F = fft2(paddedImg);` | Assumes periodic boundaries; step jumps at edges cause spectral leakage without reflection padding |
| `fftshift` | Shift zero-frequency (DC) bin to matrix center | `(F)` | Centered `M×N` spectrum | Places DC at center so symmetric weave peaks `(+fy,+fx)` and `(-fy,-fx)` are intuitive to locate and visualize | `Fc = fftshift(fft2(patch));` | Must be paired with `ifftshift` (not a second `fftshift`) on odd-sized dimensions |
| `ifftshift` | Inverse shift moving centered DC back to `(1,1)` | `(Fc)` | Unshifted `M×N` spectrum | Restores standard `ifft2` frequency ordering cleanly for both even and odd padded dimensions | `rec = ifft2(ifftshift(Ffilt));` | Mixing up `fftshift` and `ifftshift` introduces phase flips on odd-sized images |
| `ifft2` | Inverse 2D Fast Fourier Transform (frequency → spatial) | `(F)` | Reconstructed spatial matrix | Reconstructs the weave-suppressed residual `R_fourier` and extracted periodic weave `I_periodic` | `R = real(ifft2(ifftshift(Ffilt)));` | Any asymmetry in frequency mask produces nonzero imaginary components |
| `abs` | Magnitude of real or complex numbers | `(X)` | Nonnegative double array | Computes Fourier power/magnitude spectra and two-sided intensity/DoG anomaly amplitudes | `S = abs(fine - coarse);` | Discards sign (dark vs. bright defects map identically to positive magnitude) |
| `conv2` | Exact 2D linear convolution | `(A, B, 'same')` | Convolved 2D array | Computes fast separable box sums (`ones(W,1)` then `ones(1,W)`) for ROI-normalized local std and RMS energy | `s = conv2(conv2(X, ones(32,1),'same'), ones(1,32),'same');` | Zero-pads outside array unless compensated by dividing by local valid-ROI count |
| `imfilter` | Image filtering with configurable boundary padding | `(I, h, padding)` | Filtered image | Standard spatial filtering utility referenced in classical directional/box filtering comparisons | `Y = imfilter(I, h, 'replicate');` | Separable 1D `conv2` is simpler and faster for unweighted rectangular regional windows |
| `std` | Sample standard deviation | `(v)` | Positive scalar | Measures frame-level texture spread and per-channel Gabor dispersion on normal pixels | `s = std(I(roi));` | Sensitive to heavy tails or outlier pixels compared to scaled `MAD` |
| `median` | Robust 50th-percentile location statistic | `(v)` | Scalar median | Aggregates per-image calibration quantiles and computes robust MAD without outlier distortion | `m = median(qVec);` | Less statistically efficient than mean for pure Gaussian data, but far safer with outliers |
| `gabor` | Construct 2D Gabor filter bank object | `(wavelengths, orientations, ...)` | `gabor` array | Builds the exact 12-filter bank (`[4,8,16] × [0,45,90,135]`) for Step 3D comparisons | `bank = gabor([4 8 16], [0 45 90 135]);` | Fixed wavelengths/orientations are sensitive to fabric stretch or skew drift (`0030/0068/0069`) |
| `imgaborfilt` | Apply Gabor filter bank to a 2D image | `(I, bank)` | Magnitude (and optional phase) stack | Extracts 12 orientation-wavelength magnitude planes on raw and signed contrast-normalized scans | `mag = imgaborfilt(Inorm, bank);` | Computationally heavy (~950 ms per `256×4096` scan, ~40× slower than DoG/Fourier) |

---

## 7. Beginner-Friendly Study Notes (Presentation Q&A Guide)

- **Spatial Scale:** The physical pixel width of structures a filter responds to. Small `σ` (`0.7–1 px`) sees individual yarns (`4–6 px` weave) and tiny spots; medium `σ` (`2–8 px`) suppresses fine weave and highlights compact defects; large `σ` (`4–18 px`) sees wide shading/blobs but blurs exact borders.
- **Difference-of-Gaussians (DoG):** Subtracting a heavily blurred copy ($G_{\sigma_2}*I$) from a lightly blurred copy ($G_{\sigma_1}*I$) acts as a simple bandpass filter—removing slow illumination drift while suppressing noise finer than $\sigma_1$.
- **Frequency Domain:** Represents an image as a sum of 2D sine/cosine waves of different spatial frequencies $(f_y, f_x)$ (cycles per pixel) rather than pixel intensities $(y, x)$.
- **Periodic Texture:** A repeating geometric pattern—such as woven warp and weft yarns—whose energy concentrates into a few sharp, isolated peaks in the 2D Fourier spectrum.
- **Notch Filtering:** Multiplying the 2D Fourier spectrum by a mask $H(f_y, f_x)$ that dips near `0` around specific periodic peak pairs $(\pm f_{y,p}, \pm f_{x,p})$ while staying near `1` everywhere else, surgically attenuating regular weave patterns.
- **Fourier Residual:** The spatial image recovered by `ifft2` after notch filtering; ideally the regular fabric background disappears, leaving irregular defects visible at tight spatial resolution without large Gaussian halos.
- **Spectral Leakage and Ringing:** Sharp jumps at image edges spread energy across all frequencies (*leakage*), and abrupt binary cuts in the frequency mask cause ripple oscillations around sharp edges (*ringing*). Mirror padding prevents edge jumps, and smooth Gaussian notches prevent ringing.
- **Directional Filtering:** Using elongated (anisotropic) filters—narrow across a line and long along it—to boost thin horizontal or vertical yarn breaks while averaging out perpendicular weave ripples.
- **Local Texture Statistics:** Measuring regional texture strength (local standard deviation or local periodic weave RMS energy) in `16×16`–`64×64` windows to detect wide defects where the weave disappears even if average brightness stays similar.
- **Contrast Normalization:** Rescaling image intensities by subtracting mean/median and dividing by local or global spread (`std`/`MAD`) so frame-to-frame lighting or contrast drift does not shift texture filter magnitudes.
- **Anomaly Score Calibration:** Learning fabric-specific decision thresholds strictly from defect-free calibration images (`median(q) + 1.5·MAD(q)`) so different detectors and fabrics operate on a comparable false-alarm scale without peeking at defect labels.
- **Why Improving Detection Does Not Automatically Improve Segmentation:** A coarse filter (`DoG [4, 12]`) or broad regional window (`32×32`) can hit more defective images (higher recall/overlap), yet its blurred footprint inflates predicted area and hurts boundary IoU and MAE. Conversely, a crisp residual (`F2`) tightens boundaries and area accuracy but can split faint defects into fragments below `minArea`.

---

## 8. Remaining Limitations & External Disclosures

- **Remaining Limitations:**
  1. **Large class-`010` broken picks (`0072/0073/0075/0102/0105`):** Account for `71.1%` of dev GT pixels (`59,518 / 83,711`), capping global Micro F1 around `0.126`. Only `0102_010_03` responded strongly to `Reg_PeriodicEnergy_ImgNorm_W32` (`8,220 TP, 0 FP, IoU = 0.269`), while `0072/0073/0075/0105` remain largely undetected without causing massive global FPs.
  2. **Fabric `01` left-margin banded strip:** Still contributes `33,975` FP pixels inside the first 512 columns under `E09_E08_F2_plus_DoG28_RMS__ConfC8` (down from `38,405` in `Ref_D_P1`). This is primarily a boundary/ROI phenomenon and should be evaluated separately if addressed later.
  3. **Multi-seed normal-alarm variance under `ConfC8`:** Across 5 dev seeds, `E09_E08_F2_plus_DoG28_RMS__ConfC8` averaged `4.2 ± 3.0` alarms (range `0–8`) vs. `2.0 ± 1.0` for `Ref_D_P1` and `0.0 ± 0.0` for `F2_Fourier_ResSmooth1`.
  4. **Development-set scope:** All measurements are `dev`-split model-selection results, not independent final test performance.

- **AI Coding Assistance Disclosure:** All isolated Step 3 scripts, synthetic tests, figures, CSV reports, and study documentation in `experiments/step3_detector_improvement/` were developed with AI coding assistance (Antigravity / Gemini) under strict classical-IP, undergraduate-readability, repository-isolation, and `dev`-only data rules. Every reported metric and test outcome was executed and verified in MATLAB R2026b.
