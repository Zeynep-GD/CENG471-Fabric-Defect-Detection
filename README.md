# Fabric Defect Detection and Area Analysis Using Classical Image Processing Techniques

**CENG471 Introduction to Image Processing · Group ID17**

**Team** — Zeynep Gerçekdoğan and Duhan Demir

**Deadline** — December 17, 2026

The project will use classical MATLAB image processing to detect fabric defects, produce binary masks, locate defective regions, measure their areas, and evaluate predictions against ground truth masks. The planned methods are a local-background thresholding baseline, Gabor filter-based texture analysis, and local gray-level co-occurrence matrix (GLCM) analysis.

## Current status

P01 provides the shared configuration and interfaces. P02 verified 244 AFID images, with 147 in development and 97 in test, 104 local binary masks, and three documented exclusions. Duhan's independent dataset review and reproduction are pending. P03 adds shared preprocessing, a baseline detector, and mask cleanup. P06 adds region measurements and pixel metrics. P04 adds Gabor texture detection and per-fabric calibration. The shared pipeline and demo are planned for later stages.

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
│   ├── preprocessImage.m
│   ├── detectBaseline.m
│   ├── extractGaborFeatures.m
│   ├── detectGabor.m
│   ├── detectFabricROI.m
│   ├── gaborAnomalyScore.m
│   ├── detectGLCM.m               (future)
│   ├── postprocessMask.m
│   ├── analyzeDefects.m
│   ├── evaluateMetrics.m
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
│   ├── calibrateGabor.m
│   ├── optimizeGabor.m
│   ├── splitGaborDevelopment.m
│   ├── calibrateTexture.m         (future)
│   └── runExperiments.m           (future)
├── tests/
│   ├── testDatasetPreparation.m
│   ├── testDetection.m
│   ├── testGabor.m
│   ├── testFabricROI.m
│   └── testMetrics.m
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

## P03 baseline workflow

1. `I = preprocessImage(raw, cfg)` accepts logical, `uint8`, `uint16`, and normalized real `single` or `double` grayscale or RGB images. It converts to normalized double, uses luminance for RGB, and optionally smooths with a Gaussian of standard deviation 0.8 pixels. Smoothing repeats the nearest edge pixel outside the image.
2. `[rawMask, score] = detectBaseline(I, cfg)` estimates a background `B` by averaging the 31 × 31 neighborhood of each pixel with the same replicated border rule. The anomaly score is `abs(I - B)`. Pixels strictly above 0.08 on the normalized scale become `true` in the raw mask, so both bright and dark deviations can be detected.
3. `mask = postprocessMask(rawMask, cfg)` opens with a radius-1 disk, closes with a radius-2 disk, then removes 8-connected components smaller than 20 square pixels. A radius of 0 disables the corresponding operation. A minimum area of 0 or 1 disables component removal. Future integration should call this cleanup once on the detector output.

All three stages preserve spatial dimensions. The baseline can respond to normal weave or illumination changes. It may miss low-contrast defects or the interior of a large uniform defect when that defect becomes the local mean. Window size, threshold, and cleanup defaults are provisional. Opening and area filtering may also remove genuine small defects. Keep reference masks unchanged and use development images only to investigate parameter choices.

### Run the synthetic checks

From the repository root in MATLAB, run the following commands. MATLAB R2026b completed all three synthetic check groups. `checkcode` reported zero findings in the three sources and the test file.

```matlab
addpath(fullfile(pwd, 'tests'));
testDetection();
files = {'src/preprocessImage.m','src/detectBaseline.m', ...
    'src/postprocessMask.m','tests/testDetection.m'};
for k = 1:numel(files)
    assert(isempty(checkcode(files{k},'-id')));
end
```

### Repeat the AFID development smoke test

Run this block from the repository root with the verified AFID layout. It reproduces the foreground counts and saves one six-panel figure per image under `results/figures/p03_baseline/`. The validation run also saved `0025_019_02_dev_detail.png` by zooming the figure axes around its 9-pixel annotation.

```matlab
addpath(fullfile(pwd,'src'), fullfile(pwd,'config'));
cfg = defaultConfig();
off = cfg;
off.postprocessing.openingRadiusPx = 0;
off.postprocessing.closingRadiusPx = 0;
off.postprocessing.minRegionAreaPx = 0;
manifestPath = fullfile('dataset','manifest.csv');
opts = detectImportOptions(manifestPath,'Delimiter',',');
opts = setvartype(opts,{'image_id','image_path','mask_path','fabric_type','split'},'string');
manifest = readtable(manifestPath,opts);
dev = manifest(manifest.split == "dev",:);
ids = ["0025_019_02", "0073_010_03", "0001_000_02", "0001_000_03"];
out = fullfile('results','figures','p03_baseline');
if ~isfolder(out), mkdir(out); end

for id = ids
    row = dev(dev.image_id == id,:);
    assert(height(row) == 1);
    raw = imread(row.image_path);
    I = preprocessImage(raw,cfg);
    [rawMask,score] = detectBaseline(I,cfg);
    cleaned = postprocessMask(rawMask,cfg);
    disabled = postprocessMask(rawMask,off);
    assert(isequal(rawMask,disabled));
    assert(isequal(size(raw),size(I),size(score),size(rawMask),size(cleaned)));
    gt = false(size(rawMask));
    if row.is_defective
        gt = imread(row.mask_path);
    end
    fprintf('%s  raw=%d  cleaned=%d  disabled=%d\n', ...
        id, nnz(rawMask), nnz(cleaned), nnz(disabled));

    fig = figure('Visible','off','Position',[40 40 1450 900]);
    layout = tiledlayout(fig,6,1,'TileSpacing','compact','Padding','compact');
    title(layout,id,'Interpreter','none');
    panels = {raw,I,score,rawMask,cleaned,gt};
    labels = {'Original','Preprocessed','Absolute residual', ...
        'Raw mask / cleanup disabled','Default cleanup','Development ground truth'};
    limits = {[0 255],[0 1],[0 max(cfg.baseline.residualThreshold,max(score(:)))], ...
        [0 1],[0 1],[0 1]};
    for k = 1:numel(panels)
        ax = nexttile(layout);
        imagesc(ax,panels{k},limits{k});
        axis(ax,'image','off');
        colormap(ax,gray(256));
        title(ax,labels{k});
    end
    exportgraphics(layout,fullfile(out,id + "_dev.png"),'Resolution',120);
    close(fig);
end
```

| Development image | Label | Raw / cleanup disabled | Default cleanup |
| --- | --- | ---: | ---: |
| `0025_019_02` | Defective, 9 annotated pixels | 141,746 | 16,650 |
| `0073_010_03` | Defective, 4,796 annotated pixels | 255,534 | 14,928 |
| `0001_000_02` | Defect-free | 43,058 | 7,749 |
| `0001_000_03` | Defect-free | 243,368 | 12,437 |

Counts are predicted foreground pixels. In the defect-free examples, the weave and fabric transitions produced false detections even after cleanup. The small-defect preview shows a larger predicted patch near the annotation and surrounding weave responses. The four images are a smoke test with the shared defaults. [Detailed P03 study notes](docs/zeynep_notes.md#2026-12-06--p03-preprocessing-baseline-and-morphology)

## P06 area analysis and pixel metrics

`stats = analyzeDefects(mask)` measures a nonempty, two-dimensional logical prediction mask. A foreground pixel can connect to the eight neighbors that touch its edges or corners. The result reports `count`, `totalAreaPx = nnz(mask)`, `areaPercent = 100 * nnz(mask) / numel(mask)`, and `regions` with `Area` and `BoundingBox`. Boxes are `[x,y,width,height]` in pixels, with integer pixel centers and half-integer outer edges. A pixel at row 2, column 3 has box `[2.5,1.5,1,1]`. An all-false mask returns zero counts and area and an empty regions struct with the same fields. Connected components describe predictions. A physical defect can split into multiple components, and neighboring defects can merge.

`m = evaluateMetrics(pred, gt)` requires same-size, nonempty, two-dimensional logical masks. It counts intersections using `nnz`: TP is foreground in both masks, FP only in the prediction, FN only in the annotation, and TN in neither. The counts cover the full image. The function returns precision `TP/(TP+FP)`, recall `TP/(TP+FN)`, F1 `2*TP/(2*TP+FP+FN)`, and IoU `TP/(TP+FP+FN)`. A zero denominator gives `NaN`. F1 and IoU are zero when only one mask has foreground or two nonempty foregrounds are disjoint. On images with very small defects, background pixels can dominate accuracy even when every defect pixel is missed.

### Run the P06 checks

From the repository root in MATLAB, run the synthetic and regression tests. All passed in MATLAB R2026b, and `checkcode` returned no findings for the three new MATLAB files.

```matlab
addpath(fullfile(pwd,'tests'));
testMetrics();
testDetection();
files = {'src/analyzeDefects.m','src/evaluateMetrics.m','tests/testMetrics.m'};
for k = 1:numel(files)
    assert(isempty(checkcode(files{k},'-id')));
end
```

### Repeat the P06 development smoke test

Run from the repository root with AFID in place. The block selects only `dev` rows before reading images, applies the existing cleanup once, then reads annotations for evaluation. It writes an ignored local CSV with raw and cleaned rows.

```matlab
addpath(fullfile(pwd,'src'), fullfile(pwd,'config'));
cfg = defaultConfig();
manifestPath = fullfile('dataset','manifest.csv');
opts = detectImportOptions(manifestPath,'Delimiter',',');
opts = setvartype(opts,{'image_id','image_path','mask_path','fabric_type','split'},'string');
manifest = readtable(manifestPath,opts);
dev = manifest(manifest.split == 'dev',:);
ids = {'0025_019_02','0073_010_03','0001_000_02','0001_000_03'};
stages = {'raw','cleaned'};
report = table();
for j = 1:numel(ids)
    row = dev(dev.image_id == ids{j},:);
    assert(height(row) == 1);
    raw = imread(row.image_path);
    I = preprocessImage(raw,cfg);
    rawMask = detectBaseline(I,cfg);
    cleaned = postprocessMask(rawMask,cfg);
    gt = false(size(cleaned));
    if row.is_defective
        gt = imread(row.mask_path);
    end
    masks = {rawMask,cleaned};
    for k = 1:numel(masks)
        stats = analyzeDefects(masks{k});
        m = evaluateMetrics(masks{k},gt);
        assert(stats.totalAreaPx == m.TP + m.FP);
        fpPercent = NaN;
        if m.FP + m.TN > 0
            fpPercent = 100 * m.FP / (m.FP + m.TN);
        end
        result = table(row.image_id,string(stages{k}),nnz(gt),stats.totalAreaPx, ...
            stats.count,stats.areaPercent,m.TP,m.FP,m.FN,m.TN, ...
            m.precision,m.recall,m.f1,m.iou,fpPercent,'VariableNames', ...
            {'imageID','stage','groundTruthPx','predictedPx','componentCount','areaPercent', ...
             'TP','FP','FN','TN','precision','recall','f1','iou','falsePositivePercent'});
        report = [report;result];
    end
end
disp(report);
out = fullfile('results','metrics');
if ~isfolder(out)
    mkdir(out);
end
writetable(report,fullfile(out,'p06_dev_smoke.csv'));
```

See the measured results and hand-worked examples in the [P06 study notes](docs/zeynep_notes.md#2026-12-07--p06-defect-area-and-performance-metrics).

## P04 Gabor detection and calibration

`features = extractGaborFeatures(I,cfg)` returns H-by-W Gabor magnitudes for each filter on a preprocessed grayscale image. The 12 default channels use wavelengths 4, 8, and 16 pixels within each successive orientation 0°, 45°, 90°, and 135°. Each orientation is the direction of intensity variation across the stripes. MATLAB R2026b extends edges by replication for frequency-domain Gabor filtering and returns the original dimensions. Magnitudes stay on their original filter scales.

`gaborReference = calibrateGabor(cfg)` pools magnitude means and population standard deviations by channel and fabric using only normal development images. The local MAT-file stores the variable `gaborReference`. Each element has `fabricType` and a nested `gabor` with the following fields.

| `ref.gabor` field | Meaning |
| --- | --- |
| `mean`, `std` | Row vectors of normal magnitude means and population standard deviations. |
| `wavelengthsPx`, `orientationsDeg` | Configured filter settings as row vectors. |
| `filterPairs` | One `[wavelengthPx,orientationDeg]` row per feature channel. |
| `referenceImageIds`, `referenceImageCount`, `pixelCount` | Normal development provenance, number of images, and pooled pixels per channel. |
| `preprocessing` | Settings from `cfg.preprocessing` used to build the reference. |

`[mask,score] = detectGabor(I,cfg,ref)` accepts the matching fabric element and checks the reference channel order, settings, and statistics. It computes the RMS of the 12 absolute standardized magnitude deviations, using `max(std,1e-6)` as the denominator, and flags pixels with `score > 3` under the default settings. Apply `postprocessMask` separately, once per prediction. This method-specific format leaves room for a separate `ref.glcm` in future integration. Select the fabric at the call site.

### Run calibration and tests

```matlab
addpath(fullfile(pwd,'config'),fullfile(pwd,'experiments'),fullfile(pwd,'tests'));
cfg = defaultConfig();
gaborReference = calibrateGabor(cfg);
testGabor();
testMetrics();
testDetection();
files = {'src/extractGaborFeatures.m','src/detectGabor.m', ...
    'experiments/calibrateGabor.m','tests/testGabor.m'};
for k = 1:numel(files)
    assert(isempty(checkcode(files{k},'-id')));
end
```

### Repeat the P04 development comparison

Run this block after calibration from the repository root. Both detectors share the same preprocessing and cleanup configuration. Runtime includes preprocessing, detection, the applicable cleanup, and area analysis. Disk access, metrics, repeated extraction for illustration, and plotting are outside the timed interval. The normal examples were also used in the reference, so their scores cannot estimate performance on unseen images.

<details>
<summary>MATLAB commands for the comparison CSV and figures</summary>

```matlab
addpath(fullfile(pwd,'src'),fullfile(pwd,'config'));
cfg = defaultConfig();
saved = load(fullfile('results','calibration','gaborReference.mat'),'gaborReference');
manifestPath = fullfile('dataset','manifest.csv');
opts = detectImportOptions(manifestPath,'Delimiter',',');
opts = setvartype(opts,{'image_id','image_path','mask_path','fabric_type','split'},'string');
manifest = readtable(manifestPath,opts);
dev = manifest(manifest.split == 'dev',:);
ids = {'0025_019_02','0073_010_03','0001_000_02','0001_000_03'};
methods = {'baseline','gabor'};
stages = {'raw','cleaned'};
report = table();
figureDir = fullfile('results','figures','p04_gabor');
if ~isfolder(figureDir)
    mkdir(figureDir);
end
for j = 1:numel(ids)
    row = dev(dev.image_id == ids{j},:);
    assert(height(row) == 1);
    ref = saved.gaborReference([saved.gaborReference.fabricType] == row.fabric_type);
    assert(isscalar(ref));
    raw = imread(row.image_path);
    timer = tic;
    I = preprocessImage(raw,cfg);
    prepSec = toc(timer);
    predictions = cell(2,2);
    elapsed = zeros(2,2);
    for d = 1:numel(methods)
        timer = tic;
        if d == 1
            rawMask = detectBaseline(I,cfg);
        else
            [rawMask,score] = detectGabor(I,cfg,ref);
        end
        elapsed(d,1) = prepSec + toc(timer);
        timer = tic;
        cleaned = postprocessMask(rawMask,cfg);
        elapsed(d,2) = elapsed(d,1) + toc(timer);
        predictions(d,:) = {rawMask,cleaned};
    end
    gt = false(size(I));
    if row.is_defective
        gt = imread(row.mask_path);
    end
    for d = 1:numel(methods)
        for k = 1:numel(stages)
            mask = predictions{d,k};
            assert(islogical(mask) && isequal(size(mask),size(I),size(gt)));
            timer = tic;
            stats = analyzeDefects(mask);
            runtimeSec = elapsed(d,k) + toc(timer);
            m = evaluateMetrics(mask,gt);
            result = table(row.image_id,row.fabric_type,string(methods{d}),string(stages{k}), ...
                nnz(gt),stats.totalAreaPx,stats.count,stats.areaPercent,m.TP,m.FP,m.FN,m.TN, ...
                m.precision,m.recall,m.f1,m.iou,runtimeSec,'VariableNames', ...
                {'imageID','fabricType','method','stage','groundTruthPx','predictedPx', ...
                 'componentCount','areaPercent','TP','FP','FN','TN','precision','recall','f1','iou','runtimeSec'});
            report = [report;result];
        end
    end

    % Recompute only for displaying filter planes, outside the timing.
    features = extractGaborFeatures(I,cfg);
    assert(isequal(size(score),size(I)) && all(isfinite(score(:))));
    panels = {raw,I,features(:,:,2),features(:,:,8),score,predictions{2,1},predictions{2,2},gt,raw};
    headings = {'Original','Preprocessed','Magnitude: 8 px, 0 deg','Magnitude: 8 px, 90 deg', ...
        'RMS anomaly score','Gabor raw mask','Gabor cleaned mask','Development ground truth','Cleaned mask overlay'};
    for view = 1:(1 + row.is_defective)
        fig = figure('Visible','off','Color','white','Position',[30 30 1450 1150]);
        if view == 1
            layout = tiledlayout(fig,9,1,'TileSpacing','compact','Padding','compact');
            suffix = '_dev.png';
        else
            layout = tiledlayout(fig,3,3,'TileSpacing','compact','Padding','compact');
            suffix = '_dev_detail.png';
            [rr,cc] = find(gt);
            [~,order] = sort(cc);
            center = order(ceil(numel(order)/2));
            xx = [max(0.5,cc(center)-60) min(size(I,2)+0.5,cc(center)+60)];
            yy = [max(0.5,rr(center)-45) min(size(I,1)+0.5,rr(center)+45)];
        end
        title(layout,sprintf('%s | Gabor | fabric %s | development',row.image_id,row.fabric_type),'Interpreter','none');
        for k = 1:numel(panels)
            ax = nexttile(layout);
            imagesc(ax,panels{k});
            axis(ax,'image','off');
            colormap(ax,gray(256));
            if k == 1 || k == 9
                clim(ax,[0 255]);
            elseif any(k == [2 6 7 8])
                clim(ax,[0 1]);
            else
                colormap(ax,parula(256));
                if view == 2
                    colorbar(ax);
                end
            end
            if k == 9
                hold(ax,'on');
                red = cat(3,ones(size(I)),zeros(size(I)),zeros(size(I)));
                image(ax,red,'AlphaData',0.48*double(predictions{2,2}));
            end
            if view == 2
                xlim(ax,xx);
                ylim(ax,yy);
            end
            title(ax,headings{k});
        end
        exportgraphics(layout,fullfile(figureDir,[ids{j} suffix]),'Resolution',120);
        close(fig);
    end
end
metricDir = fullfile('results','metrics');
if ~isfolder(metricDir)
    mkdir(metricDir);
end
writetable(report,fullfile(metricDir,'p04_dev_smoke.csv'));
disp(report(:,{'imageID','method','stage','predictedPx','TP','FP','FN','f1','iou','runtimeSec'}));
```

</details>

Results are stored locally in `results/metrics/p04_dev_smoke.csv` and `results/figures/p04_gabor/`. The detail views change only plot limits after detection. [Calibration measurements and study notes](docs/zeynep_notes.md#2026-12-07--p04-gabor-texture-detection)

## P04-R Gabor development revision

`optimizeGabor()` uses seed 42 and sorted IDs to select eight normal development calibration images and four separate normal validation images per fabric. It evaluates those 28 normal images and all 63 defective development images. Keep the AFID partition and ground truth fixed. See the study notes for the selection policy and measured results. [P04-R study notes](docs/zeynep_notes.md#2026-12-07--p04-r-gabor-development-revision)

`detectFabricROI(I,cfg)` finds long, almost uniform strips connected to the left or right image edge when the neighboring pixels give evidence of contrasting texture. It keeps uncertain pixels and permits a full-image fallback. Gabor filtering still uses the full image. The optional ROI policy restricts calibration pixels and detector predictions, and a cleanup caller must intersect the cleaned prediction with the same ROI again. Evaluate against the original full-frame ground truth.

The original mode is selected by `cfg.gabor.scoreAggregation = 'rms'` and `cfg.gabor.useFabricROI = false`. Old P04 references without `roiPolicy` are interpreted as full-image references. Revised references record `roiPolicy` as `"full-image"` or `"edge-plateau-v1"` and preserve the existing `ref.gabor` fields. `calibrateGabor` accepts optional normal-development IDs in `cfg.gabor.referenceImageIds` for in-memory calibration. The optimizer exports the matching `selectedCfg` and internal-reference array together, keeping the original P04 MAT-file separate.

From the repository root in MATLAB:

```matlab
addpath(fullfile(pwd,'src'),fullfile(pwd,'config'), ...
    fullfile(pwd,'experiments'),fullfile(pwd,'tests'));
summary = optimizeGabor();
testFabricROI();
testGabor();
testMetrics();
testDetection();
testDatasetPreparation();
```

Local outputs are under `results/metrics/p04_revision/`, `results/figures/p04_revision/`, and `results/calibration/gaborReference_revised.mat`. The revised reference keeps the eight-image calibration subset so that the development comparison remains reproducible.

For later integration, load `selectedCfg` and `gaborReference` from the revised MAT-file. Select the reference with the current image's textual `fabricType`. Use the accompanying Gabor preprocessing and cleanup settings for this method, and keep the shared baseline and GLCM settings independent. Full-frame evaluation uses the same original annotation for every method.

The selected development mode uses ROI, mean aggregation, threshold 5, Gaussian disabled, the original `[4 8 16]` wavelengths, and cleanup `[1 2 20]`. Against original cleaned Gabor, defective macro F1 increased from 0.00725 to 0.05307 and normal false positives fell from 0.496% to 0.0096%. Micro recall fell from 0.1930 to 0.0853. The revised mode overlapped only six of 63 annotated images, all from fabric 02. Use it as an optional development configuration and preserve the original mode for comparison.

## Git workflow


Use the team branches `zeynep` and `duhan` for assigned work and keep `main` as the shared integration branch. Before editing, check the current branch and working tree with `git branch --show-current` and `git status --short --branch`. Review changes before committing on your own branch. Open a pull request into `main`, have the other team member review it, then merge after review. Coordinate edits to shared files.

See [PROJECT_PLAN.md](PROJECT_PLAN.md) for file ownership, development stages, and the experiment plan. Use the team branches described here for the current workflow.
