# Fabric Defect Detection and Area Analysis Using Classical Image Processing Techniques

**CENG471 Introduction to Image Processing · Group ID17**

**Team** — Zeynep Gerçekdoğan and Duhan Demir

**Deadline** — December 17, 2026

The project will use classical MATLAB image processing to detect fabric defects, produce binary masks, locate defective regions, measure their areas, and evaluate predictions against ground truth masks. The planned methods are a local-background thresholding baseline, Gabor filter-based texture analysis, and local gray-level co-occurrence matrix (GLCM) analysis.

## Current status

P01 provides the shared configuration and interfaces. P02 is technically complete on Zeynep's local checkout. The verified AFID manifest includes 244 images, with 147 in development and 97 in test. There are 104 local binary masks and three documented exclusions. Duhan's independent preview review and local reproduction are pending. Detection and the demo are planned for later stages.

## Target repository structure

```text
CENG471-Fabric-Defect-Detection/
├── main.m                         (future)
├── README.md
├── PROJECT_PLAN.md
├── .gitignore
├── config/
│   └── defaultConfig.m
├── src/
│   ├── preprocessImage.m          (future)
│   ├── detectBaseline.m           (future)
│   ├── detectGabor.m              (future)
│   ├── detectGLCM.m               (future)
│   ├── postprocessMask.m          (future)
│   ├── analyzeDefects.m           (future)
│   ├── evaluateMetrics.m          (future)
│   ├── visualizeResults.m         (future)
│   └── runDetection.m             (future)
├── dataset/
│   ├── README.md
│   ├── manifest.csv
│   ├── exclusions.csv
│   ├── defective/                 (local)
│   ├── non_defective/             (local)
│   ├── ground_truth/              (local, original annotations)
│   └── ground_truth_binary/       (local, generated)
├── experiments/
│   ├── prepareDataset.m
│   ├── calibrateTexture.m         (future)
│   └── runExperiments.m           (future)
├── tests/
│   ├── testDatasetPreparation.m
│   ├── testDetection.m            (future)
│   └── testMetrics.m              (future)
├── results/
│   ├── calibration/               (local)
│   ├── figures/                   (local)
│   └── metrics/                   (local)
└── docs/
    ├── references.md
    ├── contributions.md
    ├── zeynep_notes.md
    ├── duhan_notes.md
    ├── report/
    └── presentation/
```

| Folder | Purpose |
| --- | --- |
| `config/` | Shared MATLAB settings. |
| `src/` | Image processing, detection, analysis, evaluation, and visualization functions. |
| `dataset/` | Dataset instructions, the verified manifest, and documented exclusions. Images and masks are stored locally. |
| `experiments/` | Dataset preparation, texture calibration, and batch experiment scripts. |
| `tests/` | Detection and metric checks. |
| `results/` | Locally generated calibration files, figures, and metrics. |
| `docs/` | References, contributions, development logs, report, and presentation. |

Empty folders that Git should preserve contain `.gitkeep`. Git ignores the local raw and generated data and experiment output folders.

## MATLAB environment and local setup

Use MATLAB with Image Processing Toolbox for the project. The configuration function itself uses base MATLAB. Open the repository root as the Current Folder and run these commands in the MATLAB Command Window.

```matlab
version
ver
license('test', 'image_toolbox')
which imread
which imgaborfilt
which graycomatrix
```

Check that `ver` lists Image Processing Toolbox, the license test returns `1`, and `which` resolves all three functions. Record the MATLAB and toolbox versions used on both computers.

Create the ignored local directories from the repository root. `mkdir` also creates missing parent directories. See the [dataset instructions](dataset/README.md) for file placement.

```matlab
mkdir(fullfile('dataset', 'defective'));
mkdir(fullfile('dataset', 'non_defective'));
mkdir(fullfile('dataset', 'ground_truth'));
mkdir(fullfile('results', 'calibration'));
mkdir(fullfile('results', 'figures'));
mkdir(fullfile('results', 'metrics'));
```

With the same AFID files in place, reproduce the final manifest and canonical masks from the repository root in MATLAB. See the dataset documentation for the expected distribution and instructions for comparing the two local copies. [Dataset setup and verification](dataset/README.md#run-and-inspect)

```matlab
addpath(fullfile(pwd, 'experiments'));
manifest = prepareDataset('approved');
addpath(fullfile(pwd, 'tests'));
testDatasetPreparation();
```

## Shared configuration

The configuration can be checked from the repository root in MATLAB.

```matlab
addpath(fullfile(pwd, 'config'));
cfg = defaultConfig();
assert(isstruct(cfg) && isscalar(cfg));
assert(cfg.experiment.randomSeed == 42);
assert(isequal([cfg.experiment.developmentRatio, cfg.experiment.testRatio], [0.60, 0.40]));
disp(cfg)
```

Algorithm-related numerical defaults are provisional starting values. Use only development data to select parameters and thresholds.

| Field | Default | Meaning |
| --- | --- | --- |
| `cfg.general.defaultMethod` | `'baseline'` | Initial method selection. |
| `cfg.preprocessing.useGaussian` | `true` | Enable Gaussian smoothing. |
| `cfg.preprocessing.gaussianSigmaPx` | `0.8` | Gaussian standard deviation in pixels. |
| `cfg.baseline.backgroundWindowSizePx` | `31` | Square local background window side length in pixels. |
| `cfg.baseline.residualThreshold` | `0.08` | Absolute intensity difference on the `[0, 1]` scale. |
| `cfg.gabor.wavelengthsPx` | `[4 8 16]` | Wavelengths in pixels. |
| `cfg.gabor.orientationsDeg` | `[0 45 90 135]` | Filter orientations in degrees. |
| `cfg.gabor.scoreThreshold` | `3` | Unitless reference-normalized anomaly threshold. |
| `cfg.glcm.windowSizePx` | `32` | Square texture window side length in pixels. |
| `cfg.glcm.stridePx` | `8` | Window step in pixels. |
| `cfg.glcm.numGrayLevels` | `16` | Number of quantized gray levels. |
| `cfg.glcm.offsetsPx` | `[0 1; -1 1; -1 0; -1 -1]` | `[row, column]` offsets in pixels, one per row. |
| `cfg.glcm.scoreThreshold` | `3` | Unitless reference-normalized anomaly threshold. |
| `cfg.postprocessing.openingRadiusPx` | `1` | Disk radius in pixels for morphological opening. |
| `cfg.postprocessing.closingRadiusPx` | `2` | Disk radius in pixels for morphological closing. |
| `cfg.postprocessing.minRegionAreaPx` | `20` | Minimum connected region area in square pixels. |
| `cfg.experiment.randomSeed` | `42` | Seed for the reproducible split. |
| `cfg.experiment.developmentRatio` | `0.60` | Target fraction of images in `dev`. |
| `cfg.experiment.testRatio` | `0.40` | Target fraction of images in `test`. |

## Shared function contracts

| MATLAB signature | Responsibility |
| --- | --- |
| `cfg = defaultConfig()` | Return the shared configuration struct. |
| `I = preprocessImage(raw, cfg)` | Convert a grayscale or RGB image to an H-by-W `double` image in `[0, 1]`. |
| `[mask, score] = detectBaseline(I, cfg)` | Return the raw defect mask and numeric anomaly score. |
| `[mask, score] = detectGabor(I, cfg, ref)` | Return the raw Gabor mask and numeric anomaly score using a texture reference. |
| `[mask, score] = detectGLCM(I, cfg, ref)` | Return the raw GLCM mask and numeric anomaly score using a texture reference. |
| `mask = postprocessMask(mask, cfg)` | Apply shared morphology and filter small connected regions. |
| `stats = analyzeDefects(mask)` | Measure defect regions and total area. |
| `m = evaluateMetrics(pred, gt)` | Compare a predicted mask against a ground truth mask. |
| `result = runDetection(raw, method, cfg, ref)` | Preprocess, run the selected detector, postprocess once, and analyze defects. |
| `visualizeResults(raw, result, gt)` | Display the image and results, with `gt = []` when ground truth is unavailable. |

- Masks are H-by-W logical matrices. `true` means defective and `false` means normal. Numeric score maps match the original image's H-by-W dimensions. Preserve spatial dimensions throughout and report mismatches instead of silently resizing inputs or masks.
- `method` accepts `baseline`, `gabor`, or `glcm`. `ref` holds a fabric-specific texture reference derived only from defect-free `dev` images. Pass `[]` to `runDetection` for baseline. Ground truth is reserved for evaluation and optional visualization and must never be passed as a detection input.
- `runDetection` calls `postprocessMask` once after the selected detector returns its raw mask.

| Function | Output fields |
| --- | --- |
| `analyzeDefects` | `count`, `totalAreaPx`, `areaPercent`, `regions` (with `Area` and `BoundingBox`). |
| `evaluateMetrics` | `TP`, `FP`, `FN`, `TN`, `precision`, `recall`, `f1`, `iou`. |
| `runDetection` | `processed`, `score`, `rawMask`, `mask`, `stats`, `runtimeSec`, `method`. |

`totalAreaPx` is the number of defective pixels, and `areaPercent` is 100 times that count divided by the total number of image pixels. An empty mask has zero defects and zero area. `runtimeSec` measures preprocessing, detection, postprocessing, and area analysis. Disk I/O, plotting, and calibration are excluded. Report calibration time separately.

Use pixel counts for precision (`TP/(TP+FP)`), recall (`TP/(TP+FN)`), F1 (`2*TP/(2*TP+FP+FN)`), and IoU (`TP/(TP+FP+FN)`). A zero denominator makes precision or recall `NaN`. F1 and IoU are `NaN` when both masks are empty and zero when exactly one mask is empty. Report valid sample counts for averages, micro-averages from pooled pixel counts, and the false-positive pixel rate for defect-free images. See the [dataset manifest contract](dataset/README.md#final-manifest) for paths and split labels.

## Git workflow

Use the team branches `zeynep` and `duhan` for assigned work and keep `main` as the shared integration branch. Before editing, check the current branch and working tree with `git branch --show-current` and `git status --short --branch`. Review changes before committing on your own branch. Open a pull request into `main`, have the other team member review it, then merge after review. Coordinate edits to shared files.

See [PROJECT_PLAN.md](PROJECT_PLAN.md) for file ownership, development stages, and the experiment plan. Use the team branches described here for the current workflow.
