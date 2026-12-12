# CENG471 term project presentation

**Format** — 12 minutes 40 seconds in person, including the mandatory live demo, followed by five minutes of Q&A. Both team members should be ready to explain the full implementation and evaluation. [Course requirements in the project plan](../../PROJECT_PLAN.md)

## 1. Fabric Defect Detection and Area Analysis (0:30)

- Classical image processing in MATLAB
- CENG471 Introduction to Image Processing, Group ID17
- Zeynep Gerçekdoğan and Duhan Demir

**Speaker notes.** Open with the inspection task. Given an image of woven fabric, the application highlights suspicious pixels, groups them into regions, and estimates their area.

## 2. The inspection problem and our objectives (0:50)

- Normal weave produces strong texture
- Defects range from faint bands to tiny spots
- Localize each defect with a binary mask
- Measure region count and area
- Compare intensity and texture detectors

Figure: example_success.png

**Speaker notes.** A useful area estimate depends on finding the right pixels. A mask that touches one annotated pixel can count as a hit while greatly overstating or understating the defect area. Compare a local intensity residual, oriented filter magnitudes, and local gray-level relationships as three different signals. AFID's pixel annotations make that comparison possible. The figure shows a DEVELOPMENT success on 0050_019_03 from the dry run. [AFID paper](https://doi.org/10.2478/aut-2019-0035) · [Report background](../report/report_draft.md#related-work)

## 3. AFID data and the development/test split (1:00)

- 244 accepted images across seven fabrics
- Development: 147 images, 63 defective
- Held-out test: 97 images, 41 defective
- Stratified by fabric and defect status, seed 42
- Canonical masks derived from original annotations

**Speaker notes.** Cite Silvestre-Blanes et al. Explain the documented three exclusions and how intermediate gray values and numbered mask components are handled. In the shared development comparison, eight normal images per fabric build the texture references. The other four normal images per fabric and all 63 defective development images form the evaluation set. Freeze settings before held-out scoring. [Dataset access and manifest](../../dataset/README.md) · [Development protocol](../duhan_notes.md#2026-12-12--first-development-comparison-no-tuning)

## 4. Shared pipeline and measurements (1:00)

- Convert to grayscale and optionally smooth
- Produce a score map and thresholded mask
- Clean the mask and optionally apply fabric ROI
- Measure eight-connected regions and pixel area
- Compare with ground truth across the full frame

Figure: gui_single.png

**Speaker notes.** Images retain their original dimensions. Opening, closing, and minimum area filtering change the mask before region measurement. Area percentage is 100 times predicted foreground pixels divided by full-frame pixels. Ground truth is used to evaluate the final mask. Explain F1 as twice true positives divided by twice true positives plus false positives and false negatives. IoU divides true positives by the union of predicted and annotated foreground. [Pipeline and metrics](../report/report_draft.md#mask-cleanup-area-and-evaluation)

## 5. Baseline: local intensity residual (0:50)

- Estimate background with a 31 × 31 local mean
- Score each pixel with `|I − local mean|`
- Mark pixels with scores above 0.08
- Detect both dark and bright deviations

**Speaker notes.** Explain why intensity is normalized before using the 0.08 threshold. A local mean gives a simple estimate of background brightness. A wide, low-contrast defect may be absorbed into that estimate, while normal high-contrast weave and fabric boundaries can generate strong residuals. [Baseline mathematics](../report/report_draft.md#shared-preprocessing-and-local-residual)

## 6. Gabor: changes in oriented texture (0:55)

- Three wavelengths and four orientations
- Measure the response magnitude per channel
- Standardize against normal examples of the same fabric
- Combine deviations by RMS and threshold

**Speaker notes.** A Gaussian-windowed sinusoid responds to a particular wavelength and direction. The magnitude combines the sine and cosine responses. For each channel, take the absolute difference from the normal reference mean and divide by its standard deviation with a small floor. The original method uses the root mean square of the twelve standardized deviations and thresholds the result above 3. A fabric boundary can excite several channels. [Gabor mathematics](../report/report_draft.md#gabor-texture-detector)

## 7. GLCM: local gray-level relationships (0:55)

- Quantize intensity to 16 gray levels
- Scan 32 × 32 windows at stride 8
- Count gray-level pairs at four offsets
- Average contrast, correlation, energy, and homogeneity
- Map the maximum covering window score to each pixel

**Speaker notes.** Show how one offset defines a pair of neighboring pixels. Symmetrize and normalize the pair counts, compute each feature per offset, and average across offsets. Take the RMS of the four standardized feature deviations from the same fabric's normal windows. The original threshold is 3. The window footprint can spread a response, and a tiny anomaly can contribute too few pairs to move the features appreciably. [GLCM mathematics](../report/report_draft.md#local-glcm-detector)

## 8. Improved detector (1:10)

- Identify the fabric edges with an adaptive ROI
- Score the absolute difference of Gaussians, σ = 2 and 8 px
- Apply the 0.9999 quantile threshold for each fabric
- Open at radius 1, close at 2, and remove regions under 20 px²
- Selected from 48 variants across three DEVELOPMENT splits

**Speaker notes.** After grayscale conversion and Gaussian smoothing at σ = 0.8 px, compare 32-pixel column blocks with the central fabric using brightness and texture. Scan inward from each side to find the edge. The adaptive ROI uses a robust deviation tolerance of 5, two consecutive normal blocks, a 16 px margin, and a scan limit of 30% per side. Compute the DoG only on retained columns with symmetric padding so outside pixels cannot influence the score at the ROI boundary. For each fabric, pool ROI scores from its normal development references and use the sorted value at rank ceil(0.9999 × N). Keep scores strictly above that threshold. Choose the highest mean F1 among candidates with normal image alarm rate ≤ 0.30 and region recall ≥ 0.35. The selected settings averaged F1 0.0817 (SD 0.0018), region recall 0.377, and normal alarm rate 0.18. [Configuration](../../config/defaultConfig.m) · [Development screening](../report/dev_results_tables.md#screening-over-three-calibration-splits-mean-selection-rule-normal-alarm--030-region-recall--035-highest-f1-48-variants)

## 9. DEVELOPMENT ROI ablation (0:50)

- DoG on 91 images, seed 42
- No ROI gives the highest pixel F1, 0.0913
- Previous ROI gives zero alarms on 28 normal images
- Adaptive ROI finds more regions, 0.355 vs 0.171
- Adaptive ROI alarms on 4/28 normals vs 10/28 without ROI

Figure: roi.png

**Speaker notes.** The figure shows how the adaptive mask also excludes the prominent transition at the left edge of the illustrated strip. Read the three ablation rows in order: no ROI, previous ROI, adaptive ROI. Micro F1 is 0.0913, 0.0690, and 0.0844. Region recall is 0.171, 0.171, and 0.355. Normal image alarms are 10/28, 0/28, and 4/28. The adaptive ROI improves region recall and reduces alarms compared with no ROI, with a lower pixel F1. Compared with the previous ROI it recovers more regions at the cost of more alarms. [Development ROI ablation](../report/dev_results_tables.md#roi-ablation-dog-detector-seed-42-91-images)

## 10. DEVELOPMENT comparison (1:05)

- 63 defective and 28 normal images, seed 42
- Improved leads in micro F1 (0.0844) and IoU (0.0441)
- Baseline leads in region recall (0.789 vs 0.355 for Improved)
- Improved alarms on 4/28 normals vs 28/28 for Baseline and Gabor

Figure: comparison.png

**Speaker notes.** Read each row as micro precision / recall / F1 / IoU, followed by region recall, defective image hit share, and normal image alarm share.

Baseline: 0.0161 / 0.2133 / 0.0300 / 0.0152 | 0.789 | 0.79 | 1.00
Gabor: 0.0030 / 0.1930 / 0.0059 / 0.0029 | 0.342 | 0.29 | 1.00
GLCM: 0.0000 / 0.0000 / 0.0000 / 0.0000 | 0.000 | 0.00 | 0.57
Improved: 0.0873 / 0.0816 / 0.0844 / 0.0441 | 0.355 | 0.32 | 0.14

A normal image alarms when its final mask contains any foreground. Region recall counts annotated regions touched by a prediction. Point out that Improved recovers only 0.0816 of annotated pixels, so area estimates remain uncertain. [Development comparison](../report/dev_results_tables.md#all-methods-seed-42-63-defective--28-normal-images)

## 11. Live MATLAB GUI demo (2:00)

- Open a defective DEVELOPMENT image
- Inspect the Baseline score map and mask
- Compare all four methods against the annotation
- Zoom in and rerun with Fabric ROI enabled
- Read area, region count, and overlap metrics

Figure: gui_compare.png

**Speaker notes.** Before the talk, open the app and build both GUI reference caches. Select Development dataset, Defective, fabric 02, and image 0025_019_02. Run Baseline first and explain the green, red, and blue comparison. Click Compare all, zoom to the annotation, and point out the difference between area and overlap. Toggle Fabric ROI and rerun. The checkbox changes the retained predictions and texture references for the original methods. Improved always applies its own adaptive ROI. [GUI walkthrough](../INSTALL.md#use-the-gui)

## 12. Limitations (0:45)

- Improved hit 4/24 code 019 spots in DEVELOPMENT
- All four Improved normal alarms fell on fabric 05
- Edge trimming can discard real defects
- Annotation boundaries and source-roll IDs limit evaluation
- Fabric 05 has zero defective held-out images

Figure: example_failure.png

**Speaker notes.** The image shows a DEVELOPMENT miss on 0002_002_00 from the dry run. Use it to illustrate an individual failure. The scored development comparison found substantial variation by defect code and fabric. Relaxing cleanup did not improve the hit share for code 019 across the screened splits. A weak DoG response can leave these spots below the threshold. The adaptive ROI can also exclude true edge defects. Uncertain mask boundaries affect overlap and area estimates, and related excerpts could share a source roll across partitions. [Development results](../report/dev_results_tables.md) · [Dataset and discussion](../report/report_draft.md#discussion)

## 13. Conclusion and held-out evaluation (0:50)

- Improved trades region coverage for fewer DEVELOPMENT alarms
- TODO-TEST — Frozen held-out comparison on 97 images
- Zeynep: data preparation, baseline, Gabor, area and metrics
- Duhan: directed integration, GLCM, GUI and improved detector
- AI tools (Codex, Claude, Antigravity) drafted and tested code

**Speaker notes.** The workflow measures area from predicted masks. The development results show why image hits and area accuracy both matter. Confirm each student's individual coding, verification, and evaluation contributions before presenting. Disclose Codex assistance with code, slides, and the install guide, and Claude assistance with reviews, tests, and development runs. Credit AFID and its paper, MATLAB, Image Processing Toolbox, and any external code and licenses used. Both presenters should be ready to discuss the methods and evaluation during the five-minute Q&A.

TODO-TEST — For Baseline, Gabor, GLCM, and Improved, report scored/planned counts and errors, micro F1 and IoU, defective macro F1 and IoU with valid counts, normal false-positive pixel percentage and image alarm rate, region recall, and processing/calibration times. Record the frozen configuration, reference image IDs, and source revision. Use all pixels from normal images as the denominator for the normal false-positive pixel percentage. [Held-out protocol](../report/report_draft.md#held-out-test-evaluation--pending) · [Contributions](../contributions.md) · [References](../references.md)
