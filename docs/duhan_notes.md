# Duhan's development log

Use this template for dataset preparation, preprocessing, baseline detection, morphology, visualization, and integration. Add one entry per change, investigation, or run. Put external sources in [References](references.md) and completed individual work in [Contributions](contributions.md).

## Entry template

- Date and topic
- Goal, change, and relevant files or commits
- Input files or image IDs, configuration, and expected behavior
- Verification, observed results, and links to evidence
- Data issues, failure cases, and follow-up

## 2026-12-12 — Setup, dataset reproduction and P07-core

**Who did what (AI transparency).** Duhan directed this work, set the rules (no use of the held-out test set, no git operations without his approval, no changes to Zeynep's files or the annotations) and decided what to build and when. AI tools were used as assistants under his direction: Claude (Anthropic) ran the setup checks, the dataset audit and the approved-mode preparation and reviewed the annotation QC previews with him, and Codex (OpenAI) wrote the P07-core files below from written briefs. Claude read that code and re-ran the tests. Duhan is responsible for reading and being able to explain every file listed here.

**Environment.** MATLAB R2026b (26.2.0.3386108) on Windows 11, Image Processing Toolbox 26.2, `license('test','image_toolbox') = 1`. Repository cloned at commit `6fc91f4` (`origin/main` equals `origin/zeynep`). Local branch `duhan` created from `main`; nothing committed or pushed yet.

**Dataset.** The three AITEX archives are `.7z` files (not `.zip`). PNGs were extracted outside the repository and copied flat into `dataset/defective` (106), `dataset/non_defective` (141) and `dataset/ground_truth` (107). Original archives were not modified (SHA-256 checked before and after). `prepareDataset()` audit matched the documentation (247 images, 107 masks, 94 intermediate-gray masks, 61 non-empty masks without white pixels, 12 alpha masks, 17 annotations below 20 px). `prepareDataset('approved')` then reported: existing `manifest.csv` and `exclusions.csv` identical to the generated tables, 104 canonical masks verified, 147 dev and 97 test images. Both CSV hashes were unchanged. All 104 masks are logical, nonempty and the same size as their image.

**Annotation concern.** `0080_036_01` (weft crack, 233,499 px): the annotation outlines a wide dark band, while a thin bright line below it is not annotated. Normal fabric-01 images contain neither, so both look anomalous; the annotation may be incomplete. Annotations are not changed. Report this image as a data limitation and consider reporting metrics with and without it.

**Tests run (all passed).** `testDetection`, `testMetrics`, `testGabor`, `testFabricROI`, `testDatasetPreparation`, and the new `testRunDetection`. `checkcode`: no findings in the four new files; 12 preallocation hints in `prepareDataset.m` and 2 `fileattrib` hints in `testDatasetPreparation.m` belong to existing files and were not changed.

**Gabor reference.** `calibrateGabor(defaultConfig())` used 12 normal development images per fabric (12,582,912 pixels per channel) and took 73.8 s. The MAT-file is local only (`results/calibration/gaborReference.mat`).

**P07-core (new files).** `src/runDetection.m` (preprocess, detect, cleanup once, ROI intersection for Gabor, area), `src/visualizeResults.m`, `main.m` (single-image demo; refuses held-out test images unless `allowTest` is passed) and `tests/testRunDetection.m`. Check: baseline cleaned prediction for `0001_000_02` was 7,749 px, equal to the value in Zeynep's P03 notes; `main()` on the first development defect `0002_002_00` gave 5,868 px, equal to her P04 table.

**Open items.** Compare the sorted mask hash list (`results/mask_hashes_duhan.txt`) with Zeynep's. Ask whether she has unpushed work after 7 December. P05 GLCM and P08 experiments are not done. No held-out test image was used for any experiment.

## 2026-12-12 — P05 local GLCM detector (first version)

**Who did what.** Under Duhan's direction, Codex (AI coding agent) wrote `src/extractGLCMFeatures.m`, `src/detectGLCM.m`, `experiments/calibrateGLCM.m`, `tests/testGLCM.m` and the GLCM branch in `main.m` from a written design brief (32 px windows, stride 8, 16 gray levels, four offsets, four features averaged over offsets, RMS standardized score, pixel score = maximum over covering windows). Codex could not start MATLAB in its sandbox, so Claude read the code and ran everything. Duhan still has to study this code line by line before the oral defense.

**Verification (Claude, MATLAB R2026b).** `testGLCM` passed, including a hand-counted example and agreement with `graycomatrix`/`graycoprops` (tolerance 1e-10). All other test groups still pass. `checkcode`: no findings. Feature extraction takes 0.6 s on a 256 x 4096 image.

**Calibration.** `calibrateGLCM(defaultConfig())` used 12 normal development images per fabric (177,132 windows each) in 57 s. File: `results/calibration/glcmReference.mat` (local only).

**Smoke test, four development images only (not an evaluation, no tuning).** `0002_002_00` and `0073_010_03`: nothing detected (TP 0). `0014_006_02`: 1,020 px predicted, TP 0. Normal image `0001_000_02` (also part of the reference): 59,392 false-positive px, likely the fabric-edge transition. The first version therefore detects poorly; the held-out test set was not used.

**Next.** Shared development protocol for the three methods, a common ROI decision, and thresholds derived only from normal development images.

## 2026-12-12 — First development comparison (no tuning)

Run by Claude at Duhan's request with `evaluateDev()` (commit `ba8143b`): 91 development images (63 defective, 28 normal held out from calibration), references from 8 normal images per fabric, 0 errors. Revised Gabor was skipped because its MAT-file has not been generated here. Outputs are local under `results/metrics/dev_eval/run_20261212_142528/`.

| Method | Micro F1 | Macro F1 | Normal FP pixels (%) | Defective images hit | Normal images with any detection | Region recall |
|---|---:|---:|---:|---:|---:|---:|
| Baseline | 0.0300 | 0.0219 | 0.74 | 0.79 | 1.00 | 0.79 |
| Gabor (original) | 0.0059 | 0.0072 | 0.50 | 0.29 | 1.00 | 0.34 |
| GLCM | 0.0000 | 0.0000 | 2.42 | 0.00 | 0.57 | 0.00 |

These are development results, not final test results.

**GLCM diagnosis (development defects only).** No defect pixel exceeded the threshold 3 in any of 63 images (median of the maximum in-defect score 0.77, equal to the typical image median); 86.5% of predicted pixels lie within 400 px of the left or right edge. Unverified hypothesis: the non-fabric edge strip enters the reference and inflates the feature standard deviations. Next step: exclude it with the common ROI and measure again.

**Correction.** `0080_036_01` belongs to the test split. It was viewed only during the annotation quality review; no parameter was chosen from it. Because it is not in development, the "excluding 0080" rows of the development summary equal the main rows.

## 2026-12-12 — Optional common fabric ROI (no tuning)

Codex added the switch `cfg.general.useFabricROI` (default off) to `runDetection`, GLCM calibration and detection, and `evaluateDev('UseROI',true)`, from a written brief under Duhan's direction. Claude reviewed the diff and ran all eight test groups (passed, no `checkcode` findings in the edited files). Same 91 development images, references recalibrated with the ROI:

| Method | Micro F1 off → on | Normal FP pixels (%) off → on | Region recall off → on |
|---|---|---|---|
| Baseline | 0.0300 → 0.0319 | 0.74 → 0.64 | 0.79 → 0.79 |
| Gabor | 0.0059 → 0.0059 | 0.50 → 0.44 | 0.34 → 0.30 |
| GLCM | 0.0000 → 0.0070 | 2.42 → 2.15 | 0.00 → 0.33 |

The ROI removed no ground-truth pixel. Normal images still all raise at least one baseline or Gabor detection. The gain is small: `detectFabricROI` removes only almost perfectly uniform side strips, so textured edge areas remain. GLCM now hits some defects, but its false-positive count also rose (1.77 M → 6.30 M pixels over all 91 images). Development results only; the test split was not used.

## 2026-12-12 — Per-fabric thresholds (development only)

Run by Claude at Duhan's request (code drafted by Codex); runs in results/metrics/dev_eval/. The second sweep attempt was cut by a time limit after q=0.99 and q=0.999/0.9999 were rerun; partial folders are incomplete.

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

