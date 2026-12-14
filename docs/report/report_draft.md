# Fabric Defect Detection and Area Analysis Using Classical Image Processing Techniques

**CENG471 Introduction to Image Processing**  
**2026–2027 Fall**  
**Group ID17**

| Student | Student number |
| --- | --- |
| Zeynep Gercekdogan (Zeynep Gerçekdoğan) | TODO T01 |
| Duhan Demir | TODO T02 |

**First draft · Detector results are DEVELOPMENT results. Held-out test evaluation is pending.**

## Abstract

The selected final Improved configuration is DualStrict. It fuses Fourier and two Difference of Gaussians scales with a separate vertical-repeat disturbance branch. On 91 development images it reaches micro F1 0.6387, 44/63 defective images at IoU ≥ 0.10, 2/28 normal alarms and mean absolute area error 419 pixels. Historical DoG results below describe the development lineage.

This project investigates whether classical image processing can identify and measure defective regions in images of woven fabric. A MATLAB pipeline compares local-background residual thresholding, Gabor magnitude analysis, and sliding-window gray-level co-occurrence matrix (GLCM) analysis. Each detector produces a full-resolution anomaly score and a binary mask. Shared mask cleanup and connected-component analysis provide predicted locations and areas in pixels. Gabor and GLCM use fabric-specific references built from defect-free development images. After annotation validation and exclusions, the local AITEX Fabric Image Database (AFID) manifest contains 244 images, with 147 assigned to development and 97 reserved for test. In the first common DEVELOPMENT comparison, the baseline had the highest micro F1 of the three default methods, at 0.0300. In a separate Gabor DEVELOPMENT study, revision improved defective-image macro F1 from 0.00725 to 0.05307 while reducing micro recall from 0.19297 to 0.08527. The revised mask overlapped defects in six images, all from fabric `02`. These findings illustrate the need to measure overlap, coverage, and false alarms together. The held-out test set has yet to be evaluated.

**Keywords** — fabric inspection, defect segmentation, Gabor filters, gray-level co-occurrence matrix, mathematical morphology, pixel-level evaluation, AFID

## Introduction

A fabric image contains recurring intensity changes from the weave, possible changes in illumination, and sometimes a transition between fabric and background. A defect detector needs to distinguish departures caused by damaged fabric from ordinary variation. It must also localize the departure well enough to estimate its footprint. A mask can touch a defect and still give a poor area estimate if it marks a large surrounding patch. A mask with little foreground can miss most of a narrow defect. The project therefore treats localization and area measurement as related objectives and evaluates their behavior using the same image coordinates as the annotations.

The input is a grayscale or RGB image. The two texture methods also require the fabric type so that a reference from normal fabric of that type can be selected. The outputs are a score map, a raw mask, a cleaned mask, bounding boxes for connected predicted regions, a total predicted area, and the percentage of the frame marked defective. Ground truth is available through the prepared dataset for evaluation. The detector receives the image, method settings, and applicable normal reference. Its output remains usable when an annotation is unavailable.

The objective is to compare an interpretable intensity baseline with two texture representations under a reproducible protocol. Four questions guide the experiments.

1. How do local residual, Gabor, and GLCM masks compare in overlap, recall, and false-positive behavior when evaluated on the same images?
2. What changes when a conservative fabric region of interest (ROI) excludes uniform side strips from the prediction and from applicable calibration statistics?
3. How do thresholding, morphology, and texture window or filter scale affect fine defects, region coverage, and the plausibility of predicted area?
4. How consistent are the detectors across the fabric types and defect sizes represented in the available partitions?

The scope is classical image processing on the local AFID collection. The project measures area in image pixels and percentage of frame. Physical area would require spatial calibration. The implementation assumes a known fabric type for reference-based detection and does not implement fabric identification or defect classification. The current evidence supports comparison within development and motivates a common held-out evaluation after settings are fixed.

## Related work

Silvestre-Blanes et al. [1] document AFID as a public resource for fabric defect detection. The paper and the AITEX dataset description [2] establish the dataset context, filename conventions, and intended correspondence between the fabric image and the pixel annotation. That pairing makes localization measurable and allows an image that contains a defect to receive poor overlap scores when the predicted region is misplaced. The official mask description gives a black background and white defect regions. The project audit found intermediate values, alpha channels, and numbered mask components. The label conversion therefore matters to any comparison using the locally installed archive. Reported overlap depends on both detector behavior and the policy used to interpret the source annotations.

The baseline estimates ordinary appearance with a local mean and treats the magnitude of the residual as evidence of a defect. It requires neither a fabric-specific reference nor a texture feature bank. Its locality makes it suitable for inspecting how contrast and neighborhood size affect the output. Periodic weave, shadow boundaries, and cloth edges can also produce large residuals. A broad defect may dominate its own background window, producing a response around its boundary with limited response in its interior. The baseline thus provides an interpretable comparison for methods that measure texture directly. **TODO T03 — TODO: add and verify source** for local-background or residual thresholding in fabric inspection.

Gabor magnitudes measure the strength of local oscillations at selected wavelengths and orientations. In this project, each channel is compared with typical magnitudes from the same fabric. The magnitude combines two quadrature responses, which gives a measure of texture strength with reduced dependence on phase. The finite bank gives a direct way to inspect scale and orientation, with sensitivity tied to its chosen channels. Large deviations can also occur around a fabric boundary. The MathWorks documentation [7] supports the implementation details of the filter bank and magnitude responses. **TODO T04 — TODO: add and verify source** for scholarly work on Gabor-based fabric defect localization and its sensitivity to scale and orientation.

GLCM features describe relationships between nearby quantized intensities. Contrast weights large level differences, homogeneity gives more weight to near-diagonal pairs, energy measures concentration of the distribution, and correlation measures the dependence between paired levels. In this implementation each window averages the feature values across offsets. Direction averaging can reduce the effect of a single unusual direction, and it can also dilute a direction-specific defect. The window provides more spatial context than an individual intensity measurement, while assigning its score across the window limits the detail of the resulting mask. Gabor and GLCM consequently probe different properties of the same texture, and their failure modes can differ even under a common thresholding and cleanup interface. **TODO T05 — TODO: add and verify source** for the original GLCM feature formulation and an application to fabric inspection.

## Methodology

### Final Improved detector

The [DualStrict method guide](../DEV_CANDIDATES_TR.md) covers mirrored FFT notch filtering, two DoG scales, normal-only robust calibration, the left-edge guard, periodic weave disruption and the logical mask union. The final entry point is runDetection with method `improved`. The three comparison detectors retain their original settings.

```text
Source labels --> Validate annotations --> Canonical masks + manifest
                                               |
Normal development images and fabric IDs <-----+
           |
           +--> Preprocess --> Gabor or GLCM features --> per-fabric reference
                                                            |
Input image --> Preprocess --> Selected detector <-----------+ (texture methods)
                                   |
                            Score and raw mask
                                   |
                     Morphology and optional ROI intersection
                                   |
                                 Final mask --> connected regions and area
                                   |
                                   +--> compare with canonical mask --> pixel metrics
                                        (all-false target for verified normal images)
```

### Shared preprocessing and local residual

`preprocessImage` accepts logical, `uint8`, `uint16`, and normalized real `single` or `double` inputs. It scales integer samples to double precision before RGB-to-grayscale conversion. The output is a finite grayscale image in the interval `[0, 1]`. Optional spatial Gaussian smoothing uses replicated borders and a default standard deviation of 0.8 pixels. Replication extends the nearest edge values for the filter calculation. Processing retains the original height and width to preserve alignment with the annotation. The operations and padding are documented by MathWorks [4].

Write \(I(r,c)\) for preprocessed intensity. For a square neighborhood \(W_{r,c}\), the baseline computes

$$
B(r,c)=\frac{1}{|W_{r,c}|}\sum_{(i,j)\in W_{r,c}} I(i,j),
\qquad S_{\mathrm{base}}(r,c)=|I(r,c)-B(r,c)|.
$$

The default neighborhood is 31 × 31 pixels and uses replicated padding. A score strictly greater than 0.08 produces a foreground pixel. The absolute value makes bright and dark deviations eligible. Window size controls the spatial scale of the background estimate, and the threshold controls the intensity difference needed for detection. Smoothing can suppress isolated deviations and lower the contrast of small defects.

### Gabor texture detector

The default Gabor bank uses wavelengths of 4, 8, and 16 pixels for each of the orientations 0°, 45°, 90°, and 135°. Orientation is the direction of intensity variation across the stripes of the kernel. Filters are ordered by orientation and then by wavelength. For rotated coordinates \(u,v\), let \(E(u,v)\) be a Gaussian envelope with spreads \(\sigma_u,\sigma_v\). The real and imaginary kernels have terms \(E\cos(2\pi u/\lambda)\) and \(E\sin(2\pi u/\lambda)\). The bank uses a frequency bandwidth of one octave and a spatial aspect ratio of 0.5. If the quadrature responses of a filter are \(a_k\) and \(b_k\), its magnitude is \(F_k=\sqrt{a_k^2+b_k^2}\). The implementation uses `gabor` and `imgaborfilt` [7]. The behavior recorded for R2026b extends image borders by replication for frequency-domain filtering and returns the original frame dimensions.

For a fabric and channel \(k\), calibration pools the selected normal-development magnitudes. The population moments are \(\mu_k=\sum_j x_{jk}/N\) and \(\sigma_k=\sqrt{\max(\sum_j x_{jk}^{2}/N-\mu_k^2,0)}\). The run stores reference IDs, the number of images and pooled pixels, channel order, preprocessing settings, and ROI policy. Detection uses

$$
Z_k(r,c)=\frac{|F_k(r,c)-\mu_k|}{\max(\sigma_k,10^{-6})},
\qquad S_{\mathrm{RMS}}(r,c)=\sqrt{\frac{1}{K}\sum_{k=1}^{K} Z_k(r,c)^2}.
$$

The standard-deviation floor bounds the divisor for channels with very low variance. The default decision is \(S_{\mathrm{RMS}}>3\). The project also implements channel mean and maximum. The maximum emphasizes the strongest isolated deviation, while the mean dilutes an isolated response spread across few channels. RMS gives large deviations more weight than the mean. These are anomaly scores in reference-normalized units. The threshold is a development setting and has no probability interpretation. The revised Gabor configuration changes the aggregation, threshold, smoothing, and ROI policy as a matched package.

### Local GLCM detector

The implementation maps intensity to a level by \(q=\min(\lfloor LI\rfloor+1,L)\) with \(L=16\) by default. It moves a 32 × 32 window at stride 8 and appends a flush window when the stride would leave an uncovered trailing edge. It counts pairs whose two pixels are inside the window for each of the row-column offsets `(0,1)`, `(-1,1)`, `(-1,0)`, and `(-1,-1)`. If \(C\) is a count matrix, \(P=(C+C^{\mathsf T})/(2\sum_{i,j}C_{ij})\) is the symmetric probability matrix. A feature vector is computed for each offset:

$$
\begin{aligned}
\mathrm{contrast} &= \sum_{i,j}(i-j)^2 P_{ij}, \\
\mathrm{correlation} &= \frac{\sum_{i,j}(i-\mu)(j-\mu)P_{ij}}{\sigma^2}, \\
\mathrm{energy} &= \sum_{i,j}P_{ij}^2, \\
\mathrm{homogeneity} &= \sum_{i,j}\frac{P_{ij}}{1+|i-j|} .
\end{aligned}
$$

The symmetric matrix has the same mean \(\mu\) and variance \(\sigma^2\) for both marginals. The code sets correlation to 1 when that variance is zero. Feature values are averaged across offsets to get four features for each window. Calibration pools normal-development windows of a given fabric and computes population means and standard deviations, weighting each retained window equally. Scoring uses the absolute standardized deviations \(Z\) defined above, with the same divisor floor and RMS reduction across the four features.

A window score is assigned to every pixel it covers. In overlaps, a pixel keeps the maximum covering score, and the raw mask takes scores strictly greater than 3 by default. This mapping lets a strong window influence its full footprint. It can paint block-like regions around an anomaly, and a small defect can contribute too little to the co-occurrence distribution to raise the window score. The reference encodes feature order, window size, stride, levels, offsets, preprocessing, IDs, window count, and ROI policy.

### Fabric region of interest

The ROI checks for almost uniform columns contiguous with the left or right edge. A plateau column must have standard deviation at most 0.002 and a mean within 0.003 of the edge mean. A candidate must span at least eight columns and 2% of the width. The subsequent context must exhibit standard deviation of at least 0.02 and mean contrast from the plateau of at least 0.08. The routine keeps the transition itself. If the proposed strips would exclude more than half of the frame, it keeps the full frame. The mask depends only on the preprocessed image and does not require the annotation.

Gabor still filters the full frame. In ROI mode the normal reference pools only retained sample locations, the raw prediction is restricted to the ROI, and the cleaned prediction is intersected again. GLCM ROI calibration retains only windows wholly inside the ROI, using an integral image to count excluded pixels within each window. GLCM detection still computes full-frame window scores. Windows that cross a transition can therefore contribute scores to retained pixels. In common ROI runs, the baseline and GLCM raw masks follow their standard scoring, and the shared pipeline intersects their cleaned masks with the ROI. The ground truth and pixel denominators always retain the full frame. Excluded annotated pixels therefore count as false negatives.

### Mask cleanup, area, and evaluation

Shared cleanup applies opening with a disk of radius 1, closing with a disk of radius 2, and removal of regions smaller than 20 pixels using eight-neighbor connectivity. Opening erodes and then dilates, which can remove small or thin foreground structures. Closing dilates and then erodes, which can fill small gaps and connect nearby responses. The minimum-area filter retains a component whose size equals the configured minimum. A zero radius disables the corresponding morphology operation, and an area minimum of 0 or 1 disables area filtering [5].

`analyzeDefects` returns the number of eight-connected predicted regions, each region's foreground area, and its bounding box. For a logical mask \(M\), total area is \(\sum_{r,c}M(r,c)\) pixels and area percentage is \(100\sum_{r,c}M(r,c)/(HW)\). Bounding boxes use `[x, y, width, height]`, with half-integer outer edges around integer pixel centers [6]. Foreground area counts marked pixels. The enclosing rectangle can include background. Predicted components can merge neighboring defects or divide a single thin defect into several pieces, so component count represents observed mask structure.

True positives (TP) are foreground in both prediction and annotation. False positives (FP) are prediction-only foreground, false negatives (FN) are annotation-only foreground, and true negatives (TN) are background in both. The metrics are

$$
\mathrm{precision}=\frac{TP}{TP+FP},\quad
\mathrm{recall}=\frac{TP}{TP+FN},\quad
F_1=\frac{2TP}{2TP+FP+FN},\quad
\mathrm{IoU}=\frac{TP}{TP+FP+FN}.
$$

A zero denominator yields `NaN`. When both masks are empty, F1 and IoU are undefined. When exactly one mask is empty, F1 and IoU are zero. The micro metrics pool pixel counts over scored images. Defective-image macro F1 and IoU average the defined per-image values for defective images and require reporting the number of valid samples. The normal false-positive pixel percentage pools FP over normal images and divides by their pooled FP + TN. Normal image false-alarm rate is the fraction of normal images with any predicted foreground. A defective image is hit when it contains at least one TP. Region recall is the fraction of eight-connected annotated regions touched by any prediction. A hit establishes contact with a region and can coexist with low IoU and poor area estimates.

## Dataset and preparation

The AFID description reports 245 images, including 105 defective and 140 defect-free images across seven fabric types at 4096 × 256 pixels [2]. The local inventory differs from the published description. It contains 247 images and 107 source masks. The local audit reports 106 images in the defective directory and 141 in the defect-free directory. The image and mask for `0094_027_05` are 3796 × 256 pixels and retain that size. The other 246 images and 106 source masks are 4096 × 256. These figures are dataset inventory, and the accepted manifest is the basis of the experiment denominators. [Local audit and inventory](../../dataset/README.md#local-audit)

Original image IDs follow `nnnn_ddd_ff` for image number, defect code, and fabric code. Verified normal images use defect code `000` and have empty mask paths. The manifest imports IDs, paths, splits, and fabric codes as strings to preserve leading zeros. Preparation writes canonical masks to a separate directory from the original annotations.

The initial binary-only assumption would have rejected many source masks. The audit found 94 masks with intermediate intensities, 61 without white pixels, and 12 with partially opaque pixels. All 106 nonempty source masks had zero-valued background. The local policy treats `gray > 0` as candidate foreground after checking the image representation. For this copy, partial alpha also occurred on background and no pixel in those masks was fully transparent. Alpha leaves the candidate unchanged. The code intersects with positive alpha when zero-gray background is consistently transparent and blocks ambiguous cases. The two numbered groups are assessed by component and combined by pixelwise OR. The approved canonical PNGs are read back and checked against the logical candidates and image dimensions. Diagnostic previews and mask statistics supported the documented preparation decision [3]. [Annotation policy](../../dataset/README.md#project-annotation-policy)

The fixed exclusions remove `0100_025_08` for its missing annotation and missing normal reference, `0106_010_03` for its entirely black annotation with neither palette nor alpha, and `0018_00_01` for its nonstandard filename and unverified normal identity. The separate `0018_000_01` is retained. The manifest holds 104 defective and 140 defect-free images. Zeynep ran approved preparation. Duhan's later log records an assisted reproduction with matching existing CSVs and verified masks. The cross-machine mask-hash comparison is pending (T07). The dataset README lists ZIP filenames and Duhan's log records `.7z` downloads. Both workflows require the flat PNG layout. [Dataset preparation](../../dataset/README.md#local-file-placement) and [Duhan’s reproduction log](../duhan_notes.md)

| Fabric | Development normal | Development defective | Test normal | Test defective |
| --- | ---: | ---: | ---: | ---: |
| `00` | 12 | 4 | 8 | 3 |
| `01` | 12 | 7 | 8 | 5 |
| `02` | 12 | 23 | 8 | 15 |
| `03` | 12 | 18 | 8 | 12 |
| `04` | 12 | 6 | 8 | 4 |
| `05` | 12 | 1 | 8 | 0 |
| `06` | 12 | 4 | 8 | 2 |
| **Total** | **84** | **63** | **56** | **41** |

The split targets 60% development and 40% test within each fabric and defect-status stratum. It uses sorted paths, seed 42, MATLAB's Twister generator, and `randperm`. The grouping rule keeps exact decoded duplicates with the same labels together, and a stratum with a single group stays in development. Development and test IDs are disjoint. The absence of source-roll identifiers limits the independence that can be verified between fabric excerpts. Fabric `05` contributes a normal test sample group and has no defective test images, so its held-out defect recall is undefined. [Manifest and split policy](../../dataset/README.md#final-manifest)

## Implementation and reproducibility

The repository uses MATLAB functions, shared configuration, and separate experiment entry points. `main.m` demonstrates single-image processing and displays the result. `runDetection.m` validates the method, preprocesses the image, calls the selected detector, checks the shape of its score and mask, applies cleanup once, intersects with the ROI when selected, and computes regions. Its `runtimeSec` covers preprocessing through area analysis, with disk reads, calibration, plotting, and metric calculations outside the timer. `visualizeResults.m` displays the original, preprocessed image, score, masks, and final overlay. When a ground truth mask is provided, it adds the annotation and a three-color TP, FP, and FN overlay.

| Files | Responsibility |
| --- | --- |
| `config/defaultConfig.m` | Default detector, preprocessing, feature, morphology, and split settings. |
| `main.m`, `src/runDetection.m`, `src/visualizeResults.m` | Single-image entry point, shared pipeline, and diagnostic figure. |
| `src/preprocessImage.m`, `src/detectBaseline.m`, `src/postprocessMask.m` | Image conversion, local-background residual, and shared mask cleanup. |
| `src/extractGaborFeatures.m`, `src/detectGabor.m`, `src/gaborAnomalyScore.m` | Filter bank, reference compatibility, and channel reduction. |
| `src/extractGLCMFeatures.m`, `src/detectGLCM.m`, `src/detectFabricROI.m` | Batched co-occurrence counts, window-to-pixel scoring, and side-strip detection. |
| `src/analyzeDefects.m`, `src/evaluateMetrics.m` | Connected regions, area, and pixel metrics. |
| `experiments/prepareDataset.m` | Audit, exclusions, canonical masks, and manifest. |
| `experiments/calibrateGabor.m`, `experiments/calibrateGLCM.m`, `experiments/calibrateThreshold.m` | Normal-development texture references and per-fabric threshold calibration. |
| `experiments/splitGaborDevelopment.m`, `experiments/optimizeGabor.m`, `experiments/evaluateDev.m` | Internal development partitions, Gabor selection study, and shared fixed-configuration evaluation. |
| `tests/` | Synthetic and regression checks for dataset preparation, detection, metrics, each texture approach, ROI, integration, and development evaluation. |

The required environment is MATLAB with Image Processing Toolbox. Duhan's log records MATLAB R2026b build `26.2.0.3386108`, Windows 11, and Image Processing Toolbox 26.2. The project plan records R2026b Update 1 on Windows 10 with Image Processing Toolbox for Zeynep. Her exact toolbox version and the environment metadata for the final run are pending confirmation (T06). The code uses toolbox functions for image operations, Gabor magnitudes, morphology, and region measurements. GLCM pair counting and feature formulas are implemented in the project and checked against `graycomatrix` and `graycoprops` in the synthetic test. The GLCM extractor quantizes the image once, constructs pair-code arrays by offset, and batches window histograms to limit temporary storage. The Gabor study notes report that a full-size stack of 12 double magnitude planes occupies 96 MiB before additional Fourier work arrays. [Project plan](../../PROJECT_PLAN.md#matlab-ortam-kontrolü) and [development logs](../duhan_notes.md)

From the repository root in MATLAB, use the flat AFID PNG layout described in the dataset README, then run the preparation audit. Run approved mode after confirming the expected dataset and annotation policy. The following commands document reproduction of the baseline demo, the default texture references, and the shared DEVELOPMENT comparisons:

```matlab
version
ver
license('test','image_toolbox')
addpath(fullfile(pwd,'config'),fullfile(pwd,'src'), ...
        fullfile(pwd,'experiments'),fullfile(pwd,'tests'));
prepareDataset();
manifest = prepareDataset('approved');
testDatasetPreparation();
testDetection(); testMetrics(); testGabor(); testFabricROI();
testGLCM(); testRunDetection(); testEvaluateDev();
cfg = defaultConfig();
main();
calibrateGabor(cfg);
calibrateGLCM(cfg);
methods = ["baseline","gabor","glcm"];
evaluateDev('Methods',methods);
evaluateDev('Methods',methods,'UseROI',true);
```

`main()` selects the first defective development row and uses the baseline. For a texture demo, pass a development image's relative manifest path and `gabor` or `glcm` to select the matching default MAT-file reference. The demo guards recognized test paths with `allowTest`. The development runner filters to development rows before calibration and detection. Its output folder contains `per_image.csv`, `summary.csv`, `summary_by_fabric.csv`, `protocol.txt`, and `errors.csv` when scoring fails. The protocol records image roles, methods, ROI status, MATLAB version, and a revision identifier when available.

The current runner also accepts `ThresholdQuantile` for baseline, original Gabor, and GLCM. It pools normal calibration scores by fabric within the active ROI policy, sorts them, and takes the order statistic at rank \(\lceil qN\rceil\). When requested, it writes the resulting thresholds to `thresholds.csv`. The documented shared runs below used fixed thresholds.

Run `optimizeGabor()` to reproduce the separate Gabor DEVELOPMENT study. Its local revised MAT-file stores `selectedCfg` with its matching `gaborReference`. `evaluateDev` can include `gabor_revised` when that file is available and checks that its reference IDs match the internal calibration split. The original and revised Gabor preprocessing settings belong to their respective references. `main.m` loads the default texture reference files. Reproducing the revised method outside the experiment runner requires passing its saved configuration and fabric reference to `runDetection`. [Preparation and demo instructions](../../README.md) and [Gabor revision instructions](../../README.md#p04-r-gabor-development-revision)

## Experiments and results

### DEVELOPMENT smoke tests and verification

The early baseline smoke test used four development images and compared the raw prediction with default morphology. Its counts establish how cleanup affects area and overlap on selected cases. On `0025_019_02`, all nine annotated pixels remained in the cleaned baseline prediction, but 16,641 predicted pixels were false positives. On `0073_010_03`, cleanup reduced false positives from 254,292 to 14,895 and true positives from 1,242 to 33. On the normal DEVELOPMENT examples `0001_000_02` and `0001_000_03`, cleaned predictions still marked 7,749 and 12,437 pixels. The first Gabor smoke test missed both annotated defects already at the raw threshold. Its two normal examples belonged to its calibration data. The first GLCM smoke test also had no annotated overlap on the defective examples it inspected, and one normal example was itself a calibration image. These checks illustrate failure modes under defaults. The shared comparison below evaluates normal images outside texture calibration. [Baseline and Gabor notes](../zeynep_notes.md) and [GLCM notes](../duhan_notes.md)

Synthetic checks cover residuals, morphology, area, metric edge cases, and Gabor channel order and reference compatibility. The GLCM test includes hand counts and agreement with toolbox features at tolerance `1e-10`. Duhan's common ROI entry records all eight test groups passing. [Recorded verification](../duhan_notes.md)

### Shared comparison — DEVELOPMENT results

For each fabric the internal protocol sorts IDs and uses seed 42 to separate eight normal calibration images from four normal evaluation images. With all 63 defective development images added, the evaluation group contains 91 images, including 28 normals. Original Gabor and GLCM references are fitted to the same normal-calibration IDs. Baseline needs no texture reference. The first shared run used the default full-frame settings and reported zero scoring errors. The revised Gabor MAT-file was unavailable on that checkout and its method was skipped. This table therefore covers the three recorded default methods. [Duhan’s shared run](../duhan_notes.md#2026-12-12--first-development-comparison-no-tuning)

| Method | Micro F1 | Defective macro F1 | Normal FP pixels (%) | Defective images hit (fraction) | Normal images with any detection (fraction) | Region recall |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Baseline | 0.0300 | 0.0219 | 0.74 | 0.79 | 1.00 | 0.79 |
| Original Gabor | 0.0059 | 0.0072 | 0.50 | 0.29 | 1.00 | 0.34 |
| GLCM | 0.0000 | 0.0000 | 2.42 | 0.00 | 0.57 | 0.00 |

In these DEVELOPMENT results the baseline has the greatest overlap and coverage of the default configurations, with at least some foreground predicted in every normal evaluation image. Original Gabor reduces the pooled normal false-positive pixel percentage relative to the baseline while still marking every normal evaluation image. With default full-frame GLCM, no annotated pixel exceeded threshold 3 across the 63 defective DEVELOPMENT images. The median of the per-image maximum in-defect score was 0.77, and 86.5% of predicted pixels lay within 400 pixels of a side. A plausible mechanism is that non-fabric texture and transitions change the reference feature variance and produce large window responses near the edge. The logged diagnostic identifies a hypothesis to check with reference and score distributions.

The common ROI run retained the same evaluation images, enabled the side-strip policy, and recalibrated the texture references. The logged DEVELOPMENT result reports zero annotated pixels excluded by the ROI:

| Method | Micro F1, full → ROI | Normal FP pixels (%), full → ROI | Region recall, full → ROI |
| --- | ---: | ---: | ---: |
| Baseline | 0.0300 → 0.0319 | 0.74 → 0.64 | 0.79 → 0.79 |
| Original Gabor | 0.0059 → 0.0059 | 0.50 → 0.44 | 0.34 → 0.30 |
| GLCM | 0.0000 → 0.0070 | 2.42 → 2.15 | 0.00 → 0.33 |

For GLCM, the ROI variant reached some annotated regions while pooled false positives across all 91 images rose from 1.77 million to 6.30 million pixels. The normal-only percentage and pooled false-positive count use different image groups. The combination demonstrates why normal false alarms and defect localization should be reported separately. Baseline and original Gabor still predicted some foreground on every normal evaluation image. [Common ROI run](../duhan_notes.md#2026-12-12--optional-common-fabric-roi-no-tuning)

### Per-fabric thresholds — DEVELOPMENT results

Thresholds were set per fabric as a quantile of the detector score on the 8 calibration normal images (common ROI on; 91 development images; no test data). The three quantiles were fixed before the runs.

| Method | Threshold | Micro F1 | Defective macro F1 | Normal FP pixels (%) | Defective images hit | Normal images with any detection | Region recall |
|---|---|---:|---:|---:|---:|---:|---:|
| Baseline | fixed | 0.032 | 0.022 | 0.64 | 0.79 | 1.00 | 0.79 |
| Baseline | q=0.99 | 0.038 | 0.020 | 0.37 | 0.40 | 1.00 | 0.42 |
| Baseline | q=0.999 | 0.078 | 0.028 | 0.066 | 0.10 | 0.89 | 0.17 |
| Baseline | q=0.9999 | 0.084 | 0.036 | 0.00007 | 0.10 | 0.04 | 0.17 |
| Gabor | fixed | 0.006 | 0.007 | 0.44 | 0.25 | 1.00 | 0.30 |
| Gabor | q=0.99 | 0.006 | 0.012 | 0.87 | 0.56 | 1.00 | 0.57 |
| Gabor | q=0.999 | 0.010 | 0.019 | 0.087 | 0.14 | 0.93 | 0.21 |
| Gabor | q=0.9999 | 0.029 | 0.037 | 0.0054 | 0.14 | 0.39 | 0.21 |
| GLCM | fixed | 0.007 | 0.007 | 2.15 | 0.29 | 1.00 | 0.33 |
| GLCM | q=0.99 | 0.002 | 0.001 | 0.89 | 0.03 | 1.00 | 0.03 |
| GLCM | q=0.999 | 0.000 | 0.000 | 0.078 | 0.00 | 0.64 | 0.00 |
| GLCM | q=0.9999 | 0.000 | 0.000 | 0.0045 | 0.00 | 0.11 | 0.00 |

A higher quantile lowers false alarms and raises pixel precision, but fewer defective images are hit. No setting is good on both. GLCM does not separate defects with its current four averaged features, whatever the threshold. A final setting has not been chosen.

### Gabor revision — DEVELOPMENT results

Zeynep's separate Gabor study used an eight-normal-per-fabric calibration group, 28 independent normal DEVELOPMENT evaluation images, and all 63 defective DEVELOPMENT images. It screened full-image versus ROI references and predictions, RMS versus maximum versus mean aggregation, thresholds, Gaussian settings, cleanup settings, and a finer wavelength bank. Newly changed preprocessing and filter banks were calibrated on the same normal IDs. During candidate selection the study screened for normal false-positive pixels at or below 2%, ranked qualifying candidates by defective-image macro F1 and then macro IoU and normal false positives, and checked for annotation exclusion. ROI eligibility required at most 0.25% pooled annotation loss and no fully excluded annotation. The study's criterion for recommending a revision also required a macro F1 gain of at least 0.005 and no macro IoU decline. These are DEVELOPMENT selection criteria for that Gabor study.

| Gabor configuration | Micro precision | Micro recall | Micro F1 | Micro IoU | Defective macro F1 | Defective macro IoU | Normal FP pixels (%) | Mean s |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Original raw | 0.00309 | 0.20135 | 0.00610 | 0.00306 | 0.00775 | 0.00420 | 0.51666 | 0.998 |
| Original cleaned | 0.00298 | 0.19297 | 0.00587 | 0.00294 | 0.00725 | 0.00389 | 0.49639 | 1.004 |
| Revised raw | 0.18333 | 0.08578 | 0.11688 | 0.06207 | 0.05260 | 0.03678 | 0.01350 | 0.957 |
| Revised cleaned | 0.19764 | 0.08527 | 0.11914 | 0.06334 | 0.05307 | 0.03727 | 0.00957 | 0.960 |

Macro averages use all 63 defective DEVELOPMENT images, and micro averages pool all 91 evaluation images. The selected configuration uses ROI calibration and masking, channel mean at threshold 5, no Gaussian smoothing, the original filter bank, and the default cleanup. The revised cleaned mask overlapped six defective images, all in fabric `02`, while the original cleaned mask overlapped 18. The revised method increased precision and decreased recall. Its strongest logged example, `0014_006_02`, reached IoU 0.50337. Threshold 5 was the largest value in the initial threshold screen, and the revised result was measured on the data used to select the settings. Its figures should be interpreted as DEVELOPMENT selection evidence. [Gabor revision results](../zeynep_notes.md#measured-development-results)

### Held-out test evaluation — pending

The frozen [evaluation protocol](../FINAL_PROTOCOL.md) scores 97 images (41 defects and 56 normals) against full masks. References use the same eight normal development images per fabric as the seed-42 comparison. All test results await the approved run.

**TODO T09 — Final held-out test results, all images.** Use the frozen configurations and expand the rows for any additional approved method or controlled comparison.

| Method | Scored / planned / errors | TP / FP / FN / TN | Micro precision / recall / F1 / IoU | Defective macro F1 / IoU and valid counts | Normal FP pixel % / image false-alarm rate | Defective image hit / region recall | Processing / calibration time |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Baseline | Pending | Pending | Pending | Pending | Pending | Pending | Pending |
| Gabor | Pending | Pending | Pending | Pending | Pending | Pending | Pending |
| GLCM | Pending | Pending | Pending | Pending | Pending | Pending | Pending |
| Improved (DualStrict) | Pending | Pending | Pending | Pending | Pending | Pending | Pending |

**TODO T10 — Final held-out strata and area results.** Report by method and fabric, include small or thin defect strata with definitions fixed in advance, and include area comparisons in pixels and percentage of frame.

| Stratum | Defective / normal counts | Macro F1 / IoU and valid counts | Normal false positives | Image hits / region recall | Annotated and predicted area, with error summary |
| --- | --- | --- | --- | --- | --- |
| By fabric | Pending | Pending | Pending | Pending | Pending |
| Small or thin annotated defects | Pending | Pending | Pending | Pending | Pending |

**TODO T11 — Final examples and sensitivity table.** Include representative successes and failures with their specimen IDs, score maps, masks, annotated overlap, and measured area. If the team predefines the sensitivity comparison for the questionable annotation, include the following rows alongside the primary results.

| Held-out label treatment | Scored count by method | Micro F1 / IoU | Defective macro F1 / IoU | Coverage and area observations |
| --- | --- | --- | --- | --- |
| Full canonical test labels | Pending | Pending | Pending | Pending |
| Sensitivity analysis excluding `0080_036_01`, if confirmed before scoring | Pending | Pending | Pending | Pending |

## Discussion

The DEVELOPMENT experiments show a gap between detecting activity near a defect and measuring defect area. The baseline can intersect small annotations while marking substantial surrounding weave. The large loss of true positives after cleaning `0073_010_03` shows that cleanup can remove useful evidence as well as noise. A defect that is long overall can still produce fragments below the minimum region size. The audit reports 17 nonempty source annotations below 20 pixels and a minimum size of nine pixels before combining numbered components. Window-based scoring or a large filter response footprint can also inflate area. Full-resolution overlays and area comparisons by defect size can help explain errors that a pooled score would average away.

Side-strip exclusion controls the area where predictions may survive. The DEVELOPMENT checks recorded no annotation loss under the tested common ROI policy. Near-edge responses can remain because the method deliberately retains the transition and Gabor support or GLCM windows can cross it. Under common ROI, GLCM also changes the population of reference windows, so the result reflects both the reduced calibration support and the changed output mask. An ablation comparing calibration-only and mask-only changes would help determine their respective effects on DEVELOPMENT data. The mean-based Gabor revision reduced large false-positive regions but concentrated the remaining overlap in fabric `02`. A final method choice that uses only pooled overlap or normal false-positive rate could obscure that coverage loss.

Dataset uncertainty also limits interpretation. The intended annotation includes defect foreground, yet ambiguous boundaries and missing markings can penalize a visually plausible prediction. Duhan's audit notes flag `0080_036_01` as a possible example because of an unannotated bright line below the marked dark band. Its ID belongs to the test split. The log records that it was seen during annotation quality review only, and that it informed no parameter selection. Any sensitivity analysis should retain the full-label primary evaluation and document the exclusion separately. Separately, the lack of source-roll identifiers prevents checking roll-level partitioning, and the absence of defective test samples for fabric `05` limits per-fabric conclusions. The local dataset redistribution terms remain unverified (T12). [Dataset limitations](../../dataset/README.md) and [annotation review note](../duhan_notes.md)

## Individual contributions and learning outcomes

**Zeynep Gerçekdoğan.** The contribution record credits Zeynep with responsibility for P02 dataset validation and the P02-R annotation policy, specifying the validation, split, and handling of exceptional files, and running approved preparation to produce the local manifest and canonical masks. It also credits her with specifying P03 preprocessing, baseline, and cleanup requirements, P06 region and metric contracts, P04 Gabor calibration and comparison, and the P04-R development study. Codex assisted with implementation, audit runs, diagnostic previews, synthetic tests, development experiments, figure inspection, and documentation. Suggested learning outcomes for Zeynep to confirm include explaining why foreground conversion preserves intermediate mask values, tracing the baseline and Gabor mathematics, interpreting component geometry, and explaining the precision and coverage changes across the Gabor revision. **TODO T13 — Zeynep to confirm the contribution wording, tasks personally executed or reviewed, learning outcomes, and evidence links.** [Contribution register](../contributions.md) and [Zeynep’s notes](../zeynep_notes.md)

**Duhan Demir.** The contribution register still has an empty Duhan entry and an older pending reproduction note. His later development log records that he directed the environment and dataset reproduction work, set the development-only protocol, and commissioned P07-core integration, P05 GLCM, the shared DEVELOPMENT comparison, and the common ROI revision. Codex wrote MATLAB changes from written briefs under his direction. Claude assisted with setup, audit and preparation runs, preview review with Duhan, code review, tests, and development experiments. Suggested learning outcomes for Duhan to confirm include explaining the demo and detection contracts, deriving the window features and max-overlap scoring, interpreting the calibration and ROI tradeoffs, and reproducing metrics from the saved per-image outputs. **TODO T14 — Duhan to confirm his personal implementation, review and evaluation work, complete the contribution register with evidence, and confirm his learning outcomes after reviewing the code.** [Contribution register](../contributions.md) and [Duhan’s notes](../duhan_notes.md)

**AI assistance.** The team used AI tools, including Codex and Claude, for documented coding, verification, experiment operation, and documentation assistance. AI also assisted in assembling this draft. Both students are responsible for verifying the report and explaining the complete implementation, including the code and experiments led by the other student. **TODO T15 — Both students to confirm the disclosure and applicable course AI and toolbox rules, and record their own verification and final experiment roles.** [Project plan](../../PROJECT_PLAN.md#11-hocanın-şartları-kalıcı-ajan-kuralları-ve-teknik-rehber)

## Conclusion and future work

The project implements three classical segmentation approaches in a shared MATLAB workflow, prepares canonical AFID data, and measures predicted regions in image coordinates. The DEVELOPMENT results identify distinct failure modes. The baseline can touch many defects while producing large masks. Gabor tuning can improve overlap and reduce normal false-positive pixels while sacrificing recall and cross-fabric coverage. GLCM under the tested default representation is strongly affected by edge responses, and the optional ROI improves some aspects of coverage while leaving substantial false-positive foreground. The evidence supports completing a controlled evaluation with a common selection protocol and frozen held-out settings.

Before that run, the project can compare candidates on development using per-fabric coverage, region recall, normal false alarms, and mask area alongside overlap. Candidate analyses include checking intact and fragmented predictions around small or thin defects, examining which GLCM windows drive edge responses, and measuring morphology effects on individual defects. The test assessment should preserve full-frame evaluation and document both favorable and unfavorable examples. The final submission must render to a PDF of at least 15 pages (T16).

## References

1. Silvestre-Blanes, J., Albero-Albero, T., Miralles, I., Pérez-Llorens, R., and Moreno, J. (2019). *A Public Fabric Database for Defect Detection Methods and Results*. AUTEX Research Journal, 19(4), 363–374. [DOI 10.2478/aut-2019-0035](https://doi.org/10.2478/aut-2019-0035)
2. AITEX Fabric Image Database. [AFID download and description](https://www.aitex.es/afid/)
3. MathWorks. PNG read/write and figure export documentation. [imread](https://www.mathworks.com/help/matlab/ref/imread.html), [imwrite](https://www.mathworks.com/help/matlab/ref/imwrite.html), [exportgraphics](https://www.mathworks.com/help/matlab/ref/exportgraphics.html)
4. MathWorks. Image conversion, filtering, and boundary handling documentation. [im2double](https://www.mathworks.com/help/matlab/ref/im2double.html), [rgb2gray](https://www.mathworks.com/help/matlab/ref/rgb2gray.html), [imgaussfilt](https://www.mathworks.com/help/images/ref/imgaussfilt.html), [imfilter](https://www.mathworks.com/help/images/ref/imfilter.html), [boundary padding](https://www.mathworks.com/help/images/imfilter-boundary-padding-options.html)
5. MathWorks. Morphology and area filtering documentation. [strel](https://www.mathworks.com/help/images/ref/strel.html), [imopen](https://www.mathworks.com/help/images/ref/imopen.html), [imclose](https://www.mathworks.com/help/images/ref/imclose.html), [bwareaopen](https://www.mathworks.com/help/images/ref/bwareaopen.html)
6. MathWorks. Connected-component and region measurement documentation. [bwconncomp](https://www.mathworks.com/help/images/ref/bwconncomp.html), [regionprops](https://www.mathworks.com/help/images/ref/regionprops.html)
7. MathWorks. Gabor filter bank and response documentation. [gabor](https://www.mathworks.com/help/images/ref/gabor.html), [imgaborfilt](https://www.mathworks.com/help/images/ref/imgaborfilt.html)

## TODO register

| ID | Before submission |
| --- | --- |
| T01 | Insert Zeynep Gercekdogan's student number. |
| T02 | Insert Duhan Demir's student number. |
| T03 | TODO: add and verify source for local-background or residual thresholding in fabric inspection. |
| T04 | TODO: add and verify source for Gabor-based fabric localization and sensitivity to scale and orientation. |
| T05 | TODO: add and verify source for the original GLCM formulation and its application to fabric inspection. |
| T06 | Confirm Zeynep's exact Image Processing Toolbox version and capture the environment metadata for the final run. |
| T07 | Compare the sorted canonical mask hashes across the two checkouts and record the outcome. |
| T08 | Complete DEVELOPMENT model selection, including the revised Gabor candidate on the common protocol, and freeze the final settings, selection rules, calibration, manifest, metrics, revision, and batch command. |
| T09 | Run the frozen held-out evaluation and populate the overall test table. Archive protocol, per-image metrics, summaries, timings, and errors if present. Update the abstract and conclusion from the verified results. |
| T10 | Populate held-out per-fabric, small or thin defect, and area results. Define strata and area-error summaries before test scoring. Report valid denominators. |
| T11 | Add representative success and failure figures and decide before scoring whether to include the separate `0080_036_01` sensitivity analysis. Fill the sensitivity table if used. |
| T12 | Verify AFID raw-data usage and redistribution terms before sharing original data. |
| T13 | Zeynep to confirm contribution wording, personal execution and review, learning outcomes, and evidence links. |
| T14 | Duhan to confirm personal implementation, review and evaluation work, update his contribution record, and confirm learning outcomes after reviewing the code. |
| T15 | Both students to verify the AI disclosure and course rules, and record their own verification and final experiment roles. |
| T16 | Render and inspect the final PDF, confirm the required sections and at least 15 pages, and verify equations, diagram, tables, figures, and references. |
