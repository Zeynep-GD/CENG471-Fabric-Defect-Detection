# CENG471 term project presentation

**Format** — 12 minutes 40 seconds in person, including the mandatory live demo, followed by five minutes of Q&A. Both team members should be ready to explain the full implementation and evaluation. [Course requirements in the project plan](../../PROJECT_PLAN.md)

## 1. Fabric Defect Detection and Area Analysis (0:30)

- Classical image processing in MATLAB
- CENG471 Introduction to Image Processing · Group ID17
- Zeynep Gerçekdoğan and Duhan Demir

**Speaker notes.** Open with the inspection task. Given an image of woven fabric, the application highlights suspicious pixels, groups them into regions, and estimates their area.

**Suggested figure.** A development fabric crop beside its canonical annotation.

## 2. The inspection problem and our objectives (0:50)

- Normal weave produces strong texture
- Defects range from faint bands to tiny spots
- Localize each defect with a binary mask
- Measure region count and area
- Compare intensity and texture detectors

**Speaker notes.** A useful area estimate depends on finding the right pixels. A mask that touches one annotated pixel can count as a hit while greatly overstating or understating the defect area. Compare a local intensity residual, oriented filter magnitudes, and local gray-level relationships as three different signals. AFID's pixel annotations make that comparison possible. [AFID paper](https://doi.org/10.2478/aut-2019-0035) · [Report background](../report/report_draft.md#related-work)

**Suggested figure.** Development crops of a faint band, a tiny spot, and a normal weave patch at readable scale.

## 3. AFID data and the development/test split (1:00)

- 244 accepted images across seven fabrics
- Development: 147 images, 63 defective
- Held-out test: 97 images, 41 defective
- Stratified by fabric and defect status, seed 42
- Canonical masks derived from original annotations

**Speaker notes.** Cite Silvestre-Blanes et al. Explain the documented three exclusions and how intermediate gray values and numbered mask components are handled. In the shared development comparison, eight normal images per fabric build the texture references. The other four normal images per fabric and all 63 defective development images form the evaluation set. Freeze settings before held-out scoring. [Dataset access and manifest](../../dataset/README.md) · [Development protocol](../duhan_notes.md#2026-12-12--first-development-comparison-no-tuning)

**Suggested figure.** A split diagram with normal and defective counts and a branch from development normals to calibration.

## 4. Shared pipeline and measurements (1:00)

- Convert to grayscale and optionally smooth
- Produce a score map and thresholded mask
- Clean the mask and optionally apply fabric ROI
- Measure eight-connected regions and pixel area
- Compare with ground truth across the full frame

**Speaker notes.** Images retain their original dimensions. Opening, closing, and minimum area filtering change the mask before region measurement. Area percentage is 100 times predicted foreground pixels divided by full-frame pixels. Ground truth is used to evaluate the final mask. Explain F1 as twice true positives divided by twice true positives plus false positives and false negatives. IoU divides true positives by the union of predicted and annotated foreground. [Pipeline and metrics](../report/report_draft.md#mask-cleanup-area-and-evaluation)

**Suggested figure.** Pipeline diagram with development calibration feeding the texture detectors and annotation feeding the evaluation stage.

## 5. Baseline: local intensity residual (0:50)

- Estimate background with a 31 × 31 local mean
- Score each pixel with `|I − local mean|`
- Mark pixels with scores above 0.08
- Detect both dark and bright deviations

**Speaker notes.** Explain why intensity is normalized before using the 0.08 threshold. A local mean gives a simple estimate of background brightness. A wide, low-contrast defect may be absorbed into that estimate, while normal high-contrast weave and fabric boundaries can generate strong residuals. [Baseline mathematics](../report/report_draft.md#shared-preprocessing-and-local-residual)

**Suggested figure.** Aligned views of a development crop, its local mean, the residual, and the resulting mask.

## 6. Gabor: changes in oriented texture (0:55)

- Three wavelengths and four orientations
- Measure the response magnitude per channel
- Standardize against normal examples of the same fabric
- Combine deviations by RMS and threshold

**Speaker notes.** A Gaussian-windowed sinusoid responds to a particular wavelength and direction. The magnitude combines the sine and cosine responses. For each channel, take the absolute difference from the normal reference mean and divide by its standard deviation with a small floor. The original method uses the root mean square of the twelve standardized deviations and thresholds the result above 3. A fabric boundary can excite several channels. [Gabor mathematics](../report/report_draft.md#gabor-texture-detector)

**Suggested figure.** Gabor kernels arranged by wavelength and orientation, beside a response map for one development crop.

## 7. GLCM: local gray-level relationships (0:55)

- Quantize intensity to 16 gray levels
- Scan 32 × 32 windows at stride 8
- Count gray-level pairs at four offsets
- Average contrast, correlation, energy, and homogeneity
- Map the maximum covering window score to each pixel

**Speaker notes.** Show how one offset defines a pair of neighboring pixels. Symmetrize and normalize the pair counts, compute each feature per offset, and average across offsets. Take the RMS of the four standardized feature deviations from the same fabric's normal windows. The original threshold is 3. The window footprint can spread a response, and a tiny anomaly can contribute too few pairs to move the features appreciably. [GLCM mathematics](../report/report_draft.md#local-glcm-detector)

**Suggested figure.** A small labeled gray-level grid with an example offset, its pair-count matrix, and overlapping window outlines.

## 8. Why the original methods underperformed (1:10)

- Five faint `010` bands account for 71% of annotated defect pixels
- Tiny `019` spots occur in 24 of 63 defective evaluation images
- The left fabric edge and background drove most false alarms
- Original image-level AUC: Baseline 0.50, Gabor 0.54
- GLCM scores did not separate defects

**Speaker notes.** All five observations refer to development data. Missing a few large, faint bands can dominate pooled pixel recall. Tiny spots challenge Gaussian smoothing, window statistics, and morphological cleanup, even when their combined area is small. The left boundary can create a stronger signal than a defect. The near-chance image-level AUCs indicate weak ranking of defective versus normal images. Use the score maps to distinguish weak detector response from evidence lost during cleanup. [Development diagnosis](../duhan_notes.md#2026-12-12--first-development-comparison-no-tuning) · [Report discussion](../report/report_draft.md#discussion)

**Suggested figure.** Three development examples at readable scale: faint band, tiny spot, and left-edge false alarm, each with a score map or annotated overlay.

## 9. Improved method (0:50)

- TODO-METHOD — Insert the selected method and parameters
- Identify the development failure it targets
- Show what changed in the detection pipeline
- Record the selection rule and frozen settings

**Speaker notes.** TODO-METHOD — Add the verified scoring rule, reference policy, threshold, ROI, and mask cleanup settings. Explain how development evidence informed the design and which ablation isolates the change. Record the configuration, calibration image IDs, and source revision before held-out evaluation.

**Suggested figure.** TODO-METHOD — Annotated pipeline of the selected method with the changed stages highlighted.

## 10. Results (1:05)

- TODO-RESULTS — Development comparison
- TODO-RESULTS — Frozen held-out comparison
- Include overlap, false alarms, and processing time
- Show a representative success and failure

**Speaker notes.** Populate both tables from verified outputs. Give scored counts and errors, valid denominators for defective macro averages, and the calibration policy for each run. The normal false-positive percentage uses predicted foreground pixels divided by all pixels from normal images. Report calibration time separately from single-image processing time. Explain the main tradeoff in the talk and keep the expanded breakdown in the report. [Evaluation protocol and pending tables](../report/report_draft.md#held-out-test-evaluation--pending)

**TODO-RESULTS — Development selection table**

| Method | Scored / planned / errors | Micro F1 / IoU | Defective macro F1 / IoU (valid counts) | Normal FP pixel % | Region recall |
| --- | --- | --- | --- | --- | --- |
| Baseline | TODO | TODO | TODO | TODO | TODO |
| Original Gabor | TODO | TODO | TODO | TODO | TODO |
| GLCM | TODO | TODO | TODO | TODO | TODO |
| Improved method | TODO | TODO | TODO | TODO | TODO |

**TODO-RESULTS — Held-out test table**

| Method | Scored / planned / errors | Micro F1 / IoU | Defective macro F1 / IoU (valid counts) | Normal FP pixel % / image false-alarm rate | Processing / calibration time |
| --- | --- | --- | --- | --- | --- |
| Baseline | TODO | TODO | TODO | TODO | TODO |
| Original Gabor | TODO | TODO | TODO | TODO | TODO |
| GLCM | TODO | TODO | TODO | TODO | TODO |
| Improved method | TODO | TODO | TODO | TODO | TODO |

**Suggested figure.** TODO-RESULTS — Matched image, annotation, and prediction crops for a verified success and failure, labeled with their split and image IDs.

## 11. Live MATLAB GUI demo (2:00)

- Choose a defective development image
- Run a method and inspect the score and mask
- Compare all three methods on the same image
- Zoom into the annotation and compare with ROI enabled
- Read area, region count, and overlap metrics

**Speaker notes.** Before the talk, open the app and build both GUI caches. Select **Development dataset**, **Defective**, and fabric **02**, then choose `0025_019_02`. Run **Baseline** and explain the green, red, and blue comparison. Click **Compare all**, zoom to the annotation, and point out the metric differences. Toggle **Fabric ROI**, rerun the comparison, and explain that it changes texture calibration as well as the retained predictions. Allow time for a question about a visible discrepancy. [GUI walkthrough](../INSTALL.md#use-the-gui)

**Suggested figure.** A screenshot of **Compare Methods** with the annotation and metric columns legible, while the live app is used for the demonstration.

## 12. Limitations (0:45)

- Small or narrow defects can disappear during cleanup
- Fabric transitions can still generate false positives
- Some annotation boundaries are uncertain
- Source-roll IDs are unavailable
- Fabric `05` has no defective test sample

**Speaker notes.** Distinguish segmentation errors from evaluation limits. Overlap and predicted area depend on the quality of the annotation. Related excerpts may share a roll across partitions. The absence of defective test samples for fabric 05 limits what can be said about sensitivity for that fabric. [Dataset and discussion](../report/report_draft.md#discussion)

**Suggested figure.** One development crop with its raw and cleaned masks, showing which evidence cleanup removes.

## 13. Contributions, disclosure, and conclusion (0:50)

- Zeynep led dataset preparation and specified Baseline, Gabor, and metric requirements
- Duhan directed reproduction, pipeline integration, GLCM, and development evaluation
- Codex assisted with code and documentation
- Claude assisted with reviews, tests, and development runs
- The workflow measures defect area and exposes distinct failure modes

**Speaker notes.** Zeynep ran approved dataset preparation. Duhan set the development-only rules and directed the integration and experiment briefs. Confirm each student's personal coding, verification, and evaluation contributions and evidence before presenting. Disclose that Codex also drafted these slides and the install guide. Identify AFID and its paper, MATLAB and Image Processing Toolbox, and any external code or licenses used in the final submission. Finish with the area-measurement objective and the main verified result once TODO-RESULTS is filled. Both presenters should be ready to defend the mathematics, code, data split, and evaluation during the five-minute Q&A. [Contribution register](../contributions.md) · [Duhan's log](../duhan_notes.md) · [Project references](../references.md)

**Suggested figure.** A final development overlay labeled with the predicted area and its corresponding annotation.
