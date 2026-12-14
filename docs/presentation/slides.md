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
- Apply method-specific cleanup and fabric ROI
- Measure eight-connected regions and pixel area
- Compare with ground truth across the full frame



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

## 8. Improved combines three texture cues (1:10)

- Step 4 fabric ROI and a left-edge transition guard
- Fourier suppresses dominant normal weave frequencies
- DoG at 2/8 and 3/12 px detects local deviations
- Row offsets reveal broken horizontal repetition
- Merge local and long masks by pixelwise union

**Speaker notes.** Average the power spectra of 256×256 normal patches. Remove up to eight conjugate frequency pairs with Gaussian notches. RMS combines the threshold-normalized Fourier residual and narrow DoG. A wider DoG supplies independent local support. The repeat branch estimates the first clear minimum in vertical absolute differences. Recover elongated components supported by a second cue or a strong linear trend. DualStrict accepts weak local components only at 50 pixels or above. The area counts the union once per pixel.

## 9. Development results support DualStrict (0:50)

- 63 defective and 28 normal validation frames
- Improved pixel F1 0.6387 and 2/28 normal alarms
- IoU ≥ 0.10 on 44/63 and ≥ 0.50 on 16/63
- Area absolute error averages 419 pixels
- Five reference splits give 0–4 normal alarms

**Speaker notes.** Baseline, Gabor and GLCM yielded micro F1 0.0300, 0.0059 and 0.0000. At seed 42, Balanced hit 48 images versus 45 for DualStrict, with two normal alarms each. Across five seeds, DualStrict has 2.2 alarms versus 3.0 for Balanced, and 16.8 versus 15.0 at IoU ≥ 0.50. Simple has slightly higher micro F1 and lower area MAE but weaker small-defect retention. The defects are the same across five splits.

## 10. Large defects explain much of the gain (1:05)

- Five atkı (weft) defects contain 71% of annotated pixels
- Step 4 RMS achieves 0/5 at IoU ≥ 0.10
- Improved reaches 5/5 at that threshold
- F1 without those five still rises from 0.2482 to 0.4650
- Full-frame ground truth keeps trimmed pixels in scoring

**Speaker notes.** The old DoG prototype gave F1 0.0844. The new detector remains sensitive to defect type, and the high micro score cannot be read as a hit rate. The report contains per-image area and overlap results. Show the shape of the long defect in the live demo.

## 11. Live MATLAB GUI demo (2:00)

- Open the Development dataset
- Select 0102_010_03 and run Improved
- Compare all four methods on the same image
- Inspect pixel errors and predicted area
- Open 0009_000_06 to show a normal alarm

**Speaker notes.** Build normal references before the talk. Use Compare all for the four detec­tors. Show green for true positives, red for false positives, and blue for misses. Improved always uses its own ROI. If time permits, show 0069_023_02 as a missed crease.

## 12. Limits of localization and area (0:45)

- 18 defective development frames have no overlap
- Six of ten very small defects are touched
- 10/63 area estimates fall within ±25%
- ROI removes 3556 annotated pixels in development
- Final performance awaits the approved held-out run

**Speaker notes.** Summarize the area limitation without claiming industrial reliability. Discuss annotation uncertainty and the lack of source-roll identifiers. A mask can have a plausible area in the wrong location.

## 13. Held-out results await the frozen run (0:50)

- 97 reserved images across seven fabrics
- 56 normal development references, seed 42
- Baseline, Gabor, GLCM, and Improved all scored
- Pending results for F1, IoU, alarms, hits, and area error
- Preserve errors, outputs, and frozen Git revision

**Speaker notes.** After team approval, populate test results from summary.csv and preserve protocol.txt, summaries by fabric, per-image data, and representative masks. Credit both team members and disclose Codex, Claude, and Antigravity assistance as documented in contributions.md. Cite the AITEX dataset and MATLAB Image Processing Toolbox.
