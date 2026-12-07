# Zeynep's development log

Use this template for Gabor, GLCM, texture calibration, area analysis, evaluation metrics, and experiments. Add one entry per change, investigation, or run. Put external sources in [References](references.md) and completed individual work in [Contributions](contributions.md).

## 2026-12-06 — P02 dataset preparation

- Zeynep took on P02 on the `zeynep` branch. Codex assisted with the MATLAB validator, checks, and documentation.
- The local audit decoded 106 defective images, 141 images in the defect-free folder, and 107 masks. It found 103 exact filename matches and unresolved naming, annotation, and fabric coverage issues. See the [dataset audit](../dataset/README.md#local-audit) for observed counts and filenames.
- A temporary six-image MATLAB fixture verified manifest creation, duplicate grouping, leading zeros on CSV import, repeatable output, and preservation of an existing conflicting manifest. The fixture is separate from AFID.
- The shared settings are seed 42 and a 60%/40% target. The initial audit stopped before partitioning and the P02-R revision addressed the reported issues. Detection and calibration are later stages.

## 2026-12-06 — P02-R annotation review

- Zeynep specified the annotation and exclusion rules. Codex assisted with the validator revision, MATLAB runs, preview inspection, and documentation.
- MATLAB audited all 107 source masks and produced nine diagnostic PNGs and a per-mask CSV. All 107 annotations matched their associated images in size, including the four numbered masks. The two OR unions contained 82 and 86 foreground pixels. The `0080_036_01` candidate covers 233,499 pixels (22.27%) along a broad dark strip, making it an important example for visual review. The raw-file inventory and SHA-256 hashes matched before and after the audit. See the [dataset audit](../dataset/README.md#local-audit).
- The six-image synthetic fixture exercised positive-gray conversion, transparent background, rejection of alpha-only ambiguity, OR, logical-PNG readback, a repeatable 4/2 split, identifiers with leading zeros, duplicate grouping, and manifest conflict protection.

## 2026-12-06 — P02-FINAL

- The nine previews were reviewed with AI assistance. Zeynep ran `prepareDataset('approved')` and produced the local manifest and 104 canonical masks. Duhan's independent preview review and reproduction are pending.
- Codex reran approved mode and `testDatasetPreparation()` in MATLAB R2026b. The existing manifest contains 244 unique IDs, 104 defective and 140 normal. The 147 development IDs and 97 test IDs are disjoint. All image paths and defective mask paths exist, normal mask paths are empty, and all 104 canonical PNGs match the expected logical arrays. The full per-fabric table matches the manifest. SHA-256 hashes and modification timestamps for the raw inventory, masks, and both CSVs matched before and after. [Dataset verification](../dataset/README.md#final-manifest)
- The audit CSV shows 106 nonempty source annotations, with a minimum of 9, a maximum of 233,499, and 17 below 20 pixels before any numbered-mask unions. A 20-pixel minimum detected component area or morphological opening can remove genuine small defects. Investigate this in P03 and later development-only experiments. Fabric `05` has no defective test image.

### Technical study notes for dataset preparation

The workflow lists the raw PNGs, parses the image ID and fabric and defect codes, and matches annotations by full filename stem. Numbered source masks are converted separately before their pixelwise OR. A logical mask stores one true or false value per pixel. When a PNG has alpha, that channel describes opacity. In this AFID copy all stored alpha values are positive, so the project uses positive gray for foreground. The audit reports pixel ranges, counts, and histogram bins for reviewing that decision.

The final dataset excludes `0100_025_08` for missing annotation and reference fabric coverage, `0106_010_03` for a black annotation with no other mask channel, and `0018_00_01` for an unverified identity and label. The other rows use repository-relative paths so the same CSV works in either checkout.

After checking annotations, the approved mode assigns images to `dev` or `test` within each fabric and defect-status group. Seed 42 repeats the same random order for the same inputs; exact decoded copies are assigned together. Keeping whole images together prevents the same pixels from entering both partitions as separate samples. Source roll IDs are unavailable, so this cannot group related images from the same roll. Detector tuning and texture reference calibration use development data only. Test images and test masks are reserved for evaluation after the settings are fixed.

#### Functions in `prepareDataset.m`

Local helpers below are called inside `prepareDataset.m`. The examples illustrate those internal calls.

| Function | Inputs, outputs, and purpose | Example |
| --- | --- | --- |
| `prepareDataset` | Takes an optional mode. The default audit mode writes diagnostics and returns an empty table. Approved mode validates sources and returns the accepted manifest table. | `manifest = prepareDataset('approved')` |
| `listPngs` | Takes the dataset root and subfolder and returns relative PNG paths and any folder or filename issues. Checks one directory level. | `[files, issues] = listPngs(datasetRoot,'ground_truth')` |
| `readPng` | Takes the repo root and a relative file path and returns pixels, palette, and alpha after checking PNG metadata. | `[M,map,A] = readPng(repoRoot,maskPath)` |
| `inspectMask` | Takes pixels, optional palette, and optional alpha. Returns the logical foreground, grayscale source, and audit statistics. Raises an error for ambiguous encoding. | `[B,M,stats] = inspectMask(pixels,colors,alpha)` |
| `fullIntensity` | Takes a pixel array and returns its encoding's full-scale value for white or opaque, such as 255 for 8-bit PNG. | `fullIntensity(uint8(10))` returns 255. |
| `writeDiagnostics` | Takes the source paths, statistics, and image-to-mask mappings. Writes the audit CSV and representative previews for visual review. | `writeDiagnostics(repoRoot,masks,maskStats,statNames,sourceRows,candidateMasks,image_path,accepted)` |
| `savePreview` | Takes an output path, source images, alpha, component and combined masks, and a multiple-mask flag. Exports the diagnostic figure. | `savePreview(file,id,raw,rawMap,gray,alpha,binary,combined,true)` shows the union overlay. |
| `showPixels` | Takes a figure axis, pixels, display limits, and a heading. Renders an image at its correct aspect ratio. | `showPixels(ax,M,[0 255],'Raw mask')` |
| `saveBinaryMasks` | Takes output paths, expected logical arrays, and the accepted defective rows. Writes missing PNGs and verifies each saved array pixel by pixel. | `saveBinaryMasks(repoRoot,mask_path,candidateMasks,accepted & is_defective)` |
| `splitImages` | Takes fabrics, defect labels, duplicate groups, and experiment settings. Returns one `dev` or `test` string per row. Keeps duplicate groups together. | `split = splitImages(fabrics,labels,groups,cfg.experiment)` |
| `writeCsv` | Takes a table, output folder, filename, and an optional pre-publish callback. Compares existing CSV content and publishes only after required checks. | `writeCsv(exclusions,datasetRoot,'exclusions.csv')` |
| `deleteTemporary` | Takes the temporary CSV path and deletes that file if present. The cleanup runs after success or failure. | `deleteTemporary(temporary)` |

#### MATLAB built-ins

| Function or command | Input, output, and reason for using it | Small example and limitation |
| --- | --- | --- |
| `mfilename`, `fileparts`, `fullfile` | Resolve the current function location, split a path into components, and build a local path with the platform separator. This lets the validator run from another working folder. | `fileparts(mfilename('fullpath'))` locates the function's folder. `fullfile('dataset','ground_truth')` builds a local path. The CSV deliberately uses forward slashes. |
| `addpath`, `path`, `onCleanup` | Add the experiments or config folder to MATLAB's search path, and restore session state when the function exits. | `addpath(fullfile(pwd,'experiments'))` requires the repository as Current Folder. Restore the previous path to avoid leaking a temporary test folder into the session. |
| `dir`, `isfolder`, `isfile`, `mkdir` | Enumerate raw PNG directory entries, check paths, and create local output folders. | `dir(fullfile('dataset','defective','*.png'))` returns file metadata, with no assurance that the PNG contents are readable. |
| `regexp`, `startsWith`, `ismember` | Extract textual defect and fabric tokens, classify paths by folder, and match exact source mask names. | `regexp("0030_019_02",'^(\d{4})_(\d{3})_(\d{2})$','tokens','once')` preserves leading zeros. A valid name still says nothing about the pixels. |
| `imfinfo`, `imread` | Inspect the PNG header, then return decoded pixels, an optional palette, and an optional alpha matrix. Compare sizes against the image. | `[M,map,A] = imread(maskFile)`. A PNG header cannot establish mask semantics or correspondence. |
| `ind2rgb`, `intmax` | Convert indexed pixels through the supplied palette, and determine the white or opaque value of an integer class. | `rgb = ind2rgb(M,map)`; `intmax('uint8')` gives 255. Palette indices by themselves do not indicate brightness. Logical and normalized palette output use 1. |
| `min`, `max`, `unique`, `nnz`, `numel` | Report ranges, distinct values, foreground size, and fraction of all pixels. These summarize the encoding for visual review. | `100*nnz(M>0)/numel(M)` gives percent candidate area. A histogram or count cannot confirm spatial agreement with the defect. |
| `>`, `&`, `\|` | Make a logical foreground, require visibility in the confirmed transparent-background case, and union separate annotations pixel by pixel. | `B = (M>0) & (A>0)` for transparent backgrounds; `B = B1 \| B2` for the two numbered sources. The operands must refer to the same sized image and coordinate system. |
| `sum`, `isequal` | Find possible exact duplicate images using a pixel sum. Compare decoded pixels, palette and alpha to confirm equality. | `isequal(A,B)` checks exact equality. A matching sum alone is insufficient and near-duplicates or related rolls can be missed. |
| `rng`, `randperm`, `cumsum` | Set and restore the random state, shuffle identical-image groups within each stratum, and choose the boundary closest to the target image count. | `rng(42,'twister'); randperm(5)` gives a repeatable permutation for fixed settings. Small strata and keeping groups together can shift the ratio. |
| `table`, `array2table`, `sortrows` | Assign named columns to manifest and audit values, and order output by full image ID. | `sortrows(manifest,'image_id')`. Row order alone does not verify uniqueness. |
| `writetable`, `fileread`, `movefile` | Serialize a temporary CSV, compare it with any existing output, and publish when validation succeeds. | `writetable(T,'example.csv')` writes a CSV. A different existing manifest triggers review before replacement. |
| `detectImportOptions`, `setvartype`, `readtable` | Configure CSV import, preserve text identifiers, and return a MATLAB table. | `opts = setvartype(opts,'fabric_type','string')` preserves `"04"`. Automatic numeric inference can lose the zeros. |
| `imwrite` and PNG readback | Write a logical array as a one-bit PNG and verify its type, size and pixels using `imread`. | `imwrite(B,'example.png')`, then `isequal(imread('example.png'),B)`. A successful write alone does not verify the file. |
| `figure`, `tiledlayout`, `imagesc`, `image` | Arrange preview axes, display grayscale values, and draw a red overlay with `AlphaData` equal to the scaled candidate. | `imagesc(M,[0 255])` displays 8-bit gray on a fixed scale. Zoom changes preview axes only. |
| `histogram`, `exportgraphics` | Display counts by intensity interval and save the preview layout as a PNG. | `histogram(double(M(:)))` groups adjacent levels. The audit CSV keeps exact extrema, level counts and foreground counts. |
| `prepareDataset`, `assert`, `try/catch` | Audit before the split, prepare approved outputs, and test expected results and failures in a temporary fixture. | `prepareDataset()` generates review artifacts. `prepareDataset('approved')` records the caller's decision to proceed and still validates the files. |
| `height`, `head`, `groupsummary` | Inspect row counts, sample rows, and grouped manifest counts after the approved run. | `groupsummary(manifest,{'fabric_type','is_defective','split'})` reports group sizes. |

## 2026-12-06 — P03 preprocessing, baseline, and morphology

### Workflow and mathematics

- `I = preprocessImage(raw, cfg)` validates a nonempty grayscale or three-channel RGB array. Unsigned integer samples are divided by 255 or 65535, logical samples become 0 or 1, and normalized floating-point samples retain their scale. For RGB, the grayscale value is approximately `0.299R + 0.587G + 0.114B`. Normalizing first avoids rounding weighted mixtures back to integers. Floating-point values outside `[0,1]`, non-finite data, and unsupported types or channel counts are rejected.
- With Gaussian smoothing enabled, each output is a weighted average of nearby pixels. A Gaussian weight is proportional to `exp(-(x^2+y^2)/(2*sigma^2))`, with higher weight near the center. The kernel is normalized to sum to one. With `sigma = 0.8` pixels the filter smooths small intensity variations, which can also weaken small defects. Replicated padding extends the nearest edge value when the filter reaches outside the image. Disabling smoothing preserves the normalized grayscale values.
- `[mask, score] = detectBaseline(I, cfg)` uses weights `1/N^2` across an `N × N` square to estimate the local mean `B`. The positive odd value of `N` gives the window a single center. The code applies correlation, which places the kernel as written. Convolution reverses it across both axes and gives the same result for this symmetric kernel. Replicated padding preserves the field of view and avoids a dark frame from zero padding. The residual is `S(x,y) = abs(I(x,y) - B(x,y))`. Thresholding `S > 0.08` produces a logical mask with `true` for predicted defect pixels. The absolute value detects both signs. The current window is 31 pixels on each side and the threshold is a unitless difference on the normalized intensity scale.
- `mask = postprocessMask(mask, cfg)` uses an exact discrete disk neighborhood. Binary erosion keeps a foreground location only when the disk fits inside foreground. Dilation expands foreground to locations touched by the disk. Opening is erosion followed by dilation and can remove thin pieces or isolated points. Closing is dilation followed by erosion and can fill small holes or connect nearby patches. A connected component is a group of linked foreground pixels. Eight-connectivity includes diagonally touching pixels. The area filter keeps components with at least 20 pixels. Defaults are a 1-pixel opening radius, a 2-pixel closing radius, and a 20-square-pixel minimum area. Radius 0 disables its operation and minimum area 0 or 1 disables the final filter.
- These stages preserve dimensions. Cleanup applies to predicted masks only and will run once in the shared pipeline. Natural weave and illumination can produce large residuals. A large homogeneous defect can become the local mean, and a low-contrast defect can stay below threshold. Window size, threshold, and cleanup affect these trade-offs. Evaluate changes only on the development partition.

### MATLAB functions used in P03

| Function | Input, output, and reason | Example and limitation |
| --- | --- | --- |
| `validateattributes` | Takes a value, allowed classes, and required properties. It raises an error for invalid data and returns no value. It guards contracts before processing. | `validateattributes(I,{'double'},{'2d','finite'})`. RGB channel layout and floating-point range are also checked explicitly in preprocessing. |
| `im2double` | Takes gray or RGB pixels and returns double pixels, scaling supported integer classes to the unit interval. | `im2double(uint16([0 65535]))` returns `[0 1]`. Floating-point inputs keep their original scale, so their range must be validated first. |
| `rgb2gray` | Takes three color planes and returns a weighted luminance plane for intensity detection. | `rgb2gray(cat(3,1,0,0))` returns about 0.299. Color differences with similar luminance can disappear. |
| `imgaussfilt` | Takes a grayscale image and sigma in pixels and returns the smoothed image. Spatial filtering with explicit replication keeps edge handling consistent. | `imgaussfilt(I,0.8,'Padding','replicate','FilterDomain','spatial')`. Higher sigma can blur genuine defects. |
| `ones`, `imfilter` | Build the square uniform kernel and apply it to return a background estimate. | `imfilter(I,ones(3)/9,'replicate','same','corr')`. A local mean is easily influenced by large anomalous regions. |
| `abs`, `>` | Take the residual magnitude and compare it to a scalar to return a logical mask. | `abs([0.4 0.6]-0.5) > 0.08`. Both signs are treated alike and a score equal to the threshold is excluded. |
| `strel` | Takes a shape, radius, and disk decomposition setting. Returns the structuring element defining the neighborhood. | `strel('disk',2,0)` creates a radius-2 disk with no decomposition. The disk is sampled on a pixel grid. |
| `imopen`, `imclose` | Take a mask and structuring element and return opened or closed masks. | `imopen(BW,strel('disk',1,0))` can erase a thin defect; `imclose(BW,strel('disk',2,0))` can merge nearby detections. |
| `bwareaopen`, `bwconncomp` | Take a logical mask and connectivity. The former keeps components meeting a minimum size and the latter lists pixel indices for each component. | `bwareaopen(BW,20,8)` removes components of size 19 or smaller. `bwconncomp(BW,8).PixelIdxList` identifies components for smoke-test inspection. A small component can be genuine. |
| `assert`, `checkcode` | Make a failed test condition raise an error and run static MATLAB code analysis. | `assert(islogical(rawMask))` checks one contract. `checkcode('src/detectBaseline.m','-id')` checks code quality without running the detector. |
| `nnz`, `imagesc`, `tiledlayout`, `exportgraphics` | Count foreground pixels and display the image, residual, masks, and annotation in one saved preview. | `nnz(cleaned)` counts predicted pixels, and `exportgraphics(layout,'example.png')` saves the layout. Foreground count alone does not measure detection accuracy. |

### Verification

- MATLAB R2026b reported zero Code Analyzer findings in the three source files and `testDetection.m`. All synthetic groups passed. The checks include RGB and grayscale conversion, invalid inputs, disabled smoothing, a constant image, a known replicated-corner score, bright and dark anomalies, and mask shape and connectivity. A synthetic 9-pixel region survives with all cleanup off and is removed by the 20-pixel area filter alone. A 20-pixel component survives that same filter.
- Four AFID development images from fabrics `02` and `03` were processed with unchanged defaults. Cleanup off returned each raw mask exactly. Under full cleanup, the numbers of raw components under 20 pixels that lost all their predicted pixels were 21,351 of 21,380 for `0025_019_02`, 43,525 of 44,307 for `0073_010_03`, 13,417 of 13,429 for `0001_000_02`, and 44,157 of 44,730 for `0001_000_03`. These counts describe the combined cleanup effect on predictions. The normal fabric and edge transitions still produced false detections. The 9-pixel example's zoom shows a predicted patch near the annotation but much larger than it. Ground truth was read after detection for comparison and preview only. [Commands and foreground counts](../README.md#repeat-the-afid-development-smoke-test)
- Zeynep took on P03 to keep development moving. Codex assisted with the MATLAB implementation, tests, development runs, figure inspection, and documentation. [References](references.md)

## 2026-12-07 — P06 defect area and performance metrics

### Area analysis

`analyzeDefects(mask)` takes a nonempty H-by-W logical prediction mask and returns `count`, `totalAreaPx`, `areaPercent`, and `regions`. A `true` pixel is predicted defective. Four-connectivity follows shared edges. Eight-connectivity also follows shared corners, so two diagonal foreground pixels form one component. The output describes connected predictions. A single physical defect can produce several components, and one component can cover several defects.

For each component, `regionprops` reports its foreground pixel count and the smallest enclosing rectangle. MATLAB writes the rectangle as `[x,y,width,height]` with `x` measured across columns and `y` down rows. Pixel centers have integer coordinates and the top-left box edge is half a pixel before the first occupied column and row. A hole stays excluded from the area even when it is inside the box. Total area is the number of true pixels and percentage is `100 * totalAreaPx / numel(mask)`. No physical scale is available. An all-false mask gives zero count and area with an empty struct array that still has `Area` and `BoundingBox` fields. An all-true nonempty mask gives one component and 100% area.

**Hand calculation** — In a 4 × 5 mask, place a 2 × 2 component at rows 2–3 and columns 3–4. The result is one component, 4 foreground pixels, `100 * 4 / 20 = 20%` area, and bounding box `[2.5 1.5 2 2]`.

### Performance metrics

`evaluateMetrics(pred, gt)` compares same-size, nonempty, H-by-W logical masks directly. It counts TP with `nnz(pred & gt)`, FP with `nnz(pred & ~gt)`, FN with `nnz(~pred & gt)`, and TN with `nnz(~pred & ~gt)`. These represent correct foreground, extra foreground, missed foreground, and correct background respectively. The four counts must sum to the image pixel count.

| Metric | Formula | Undefined when |
| --- | --- | --- |
| Precision | `TP / (TP + FP)` | Prediction has no foreground. |
| Recall | `TP / (TP + FN)` | Ground truth has no foreground. |
| F1 | `2*TP / (2*TP + FP + FN)` | Both masks have no foreground. |
| IoU | `TP / (TP + FP + FN)` | Both masks have no foreground. |

Undefined values are `NaN`. F1 and IoU are zero when only one mask has foreground or when both foregrounds are present but disjoint. A high pixel accuracy can hide complete misses. For example, predicting all background in a 1,048,576-pixel image with nine annotated pixels still gives over 99.999% accuracy with zero recall. Predicted and ground truth masks are compared at their existing dimensions with no cleanup or cropping in the metric function.

**Hand calculation** — In the 4 × 4 synthetic example, the annotation is true at `(row,column)` coordinates `(1,1)`, `(1,2)`, and `(2,1)`. The prediction is true at `(1,1)`, `(1,2)`, and `(2,2)`. The intersection is two pixels and there is one unmatched pixel in each mask. This gives `TP=2, FP=1, FN=1, TN=12`, precision and recall `2/3`, F1 `4/6`, and IoU `2/4`.

### MATLAB functions used in P06

| Function | Input, output, and reason | Example and limitation |
| --- | --- | --- |
| `bwconncomp` | Takes a logical foreground image and a connectivity value. Returns a structure containing the component count and indices. | `CC = bwconncomp(mask,8)`. Connectivity can change the count and does not tell which regions are physical defects. |
| `regionprops` | Takes the connected-component structure and the requested property names. Returns area and bounding box for each component. | `regions = regionprops(CC,'Area','BoundingBox')`. The rectangle can contain background or holes. |
| `nnz` | Takes an array and returns its nonzero count. On a logical array, it counts true values. | `nnz(pred & gt)` counts the intersection. The count discards spatial position. |
| `numel` | Takes an array and returns the total number of elements. Used for area percentage and the confusion count check. | `numel(false(4,5))` is 20. It includes both foreground and background. |
| `logical`, `islogical` | The former converts values into a logical array for synthetic fixtures. The latter returns a scalar type check without changing input. | `islogical(logical([0 1]))` is true. Conversion treats nonzero values as true, so production inputs are checked through `validateattributes` and require logical type. |
| `isequal`, `size` | Compare dimensions or exact expected values. `size` returns dimension lengths and `isequal` returns a Boolean. | `isequal(size(pred),size(gt))` checks shape, which alone cannot establish spatial alignment. |
| `isnan` | Takes numeric values and returns a logical mask of NaN positions, used in tests for undefined ratios. | `isnan([NaN 0])` returns `[true false]`. NaN must be checked explicitly. |
| `assert` | Takes a Boolean condition and raises an error when it fails. Used for hand-calculated expectations and count conservation. | `assert(TP+FP+FN+TN == numel(gt))`. A passing assertion covers only the property tested. |
| `validateattributes`, `full` | Validate the class and required shape before processing. `full` makes sparse logical storage dense for connected-component analysis. | `validateattributes(mask,{'logical'},{'2d','nonempty'})`. A dense mask can require more memory. A correctly typed mask can still encode a poor prediction. |

### Verification and development-only results

MATLAB R2026b returned zero `checkcode` findings on both P06 sources and `testMetrics.m`. Synthetic area and metric checks passed, including bounding boxes, holes, diagonal connectivity, exact and disjoint overlaps, empty foreground, and invalid shape or type. The existing `testDetection()` preprocessing, baseline, and morphology checks also passed. Repeating the development run yielded a byte-identical CSV. The configuration, dataset CSVs, and image and mask inventory hashes matched before and after verification.

| Image | Stage | GT px | Pred. px | Components | Area % | TP | FP | FN | TN | Precision | Recall | F1 | IoU |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `0025_019_02` | Raw | 9 | 141746 | 21999 | 13.518 | 9 | 141737 | 0 | 906830 | 0.0000635 | 1 | 0.0001270 | 0.0000635 |
| `0025_019_02` | Cleaned | 9 | 16650 | 36 | 1.588 | 9 | 16641 | 0 | 1031926 | 0.0005405 | 1 | 0.0010805 | 0.0005405 |
| `0073_010_03` | Raw | 4796 | 255534 | 44348 | 24.370 | 1242 | 254292 | 3554 | 789488 | 0.0048604 | 0.2589658 | 0.0095417 | 0.0047937 |
| `0073_010_03` | Cleaned | 4796 | 14928 | 275 | 1.424 | 33 | 14895 | 4763 | 1028885 | 0.0022106 | 0.0068807 | 0.0033462 | 0.0016759 |
| `0001_000_02` | Raw | 0 | 43058 | 13441 | 4.106 | 0 | 43058 | 0 | 1005518 | 0 | NaN | 0 | 0 |
| `0001_000_02` | Cleaned | 0 | 7749 | 5 | 0.739 | 0 | 7749 | 0 | 1040827 | 0 | NaN | 0 | 0 |
| `0001_000_03` | Raw | 0 | 243368 | 44748 | 23.209 | 0 | 243368 | 0 | 805208 | 0 | NaN | 0 | 0 |
| `0001_000_03` | Cleaned | 0 | 12437 | 185 | 1.186 | 0 | 12437 | 0 | 1036139 | 0 | NaN | 0 | 0 |

On the nine-pixel example, cleanup retains all nine annotated pixels but leaves 16,641 false positives. On `0073_010_03`, it cuts false positives and reduces true positives from 1,242 to 33. Both normal images retain false positives, consistent with the weave and fabric/background transition responses seen in P03. Their recall is undefined because neither image has annotated foreground. These measurements cover four development images with unchanged defaults and full-frame evaluation. [Reproduction commands](../README.md#repeat-the-p06-development-smoke-test)

The smallest positive source annotation has nine foreground pixels and 17 source annotations have fewer than 20. Opening and minimum-area filtering can remove genuine small regions. Fabric `05` has no defective held-out test sample. Future detector comparisons should apply the same evaluation policy across methods.

## 2026-12-07 — P04 Gabor texture detection

### Filter and score mathematics

A Gabor filter is a localized sinusoid. Wavelength `lambda` is the number of pixels per cycle. Spatial frequency is its reciprocal, `1/lambda` cycles per pixel. For image coordinates `x` right and `y` down, MATLAB's rotated coordinates are `u = x*cos(theta) - y*sin(theta)` and `v = x*sin(theta) + y*cos(theta)`. The orientation `theta` follows the direction of variation across the stripes. At 0°, intensity varies along x and the stripes are vertical. The visible stripes run perpendicular to this direction.

The Gaussian envelope `E = exp(-0.5*((u/sigmaU)^2 + (v/sigmaV)^2))` weights the neighborhood around the filter center. The real and imaginary kernels are `E*cos(2*pi*u/lambda + phi)` and `E*sin(2*pi*u/lambda + phi)`, with `phi = 0` in this filter. MATLAB uses a one-octave frequency bandwidth and an envelope aspect ratio of 0.5 here. For bandwidth `b`, `sigmaU = (lambda/pi)*sqrt(log(2)/2)*(2^b+1)/(2^b-1)`. The other spread is `sigmaV = sigmaU/0.5`. Filtering gives two quadrature responses, whose magnitude `sqrt(realResponse^2 + imaginaryResponse^2)` measures local texture strength with reduced dependence on phase. `imgaborfilt` returns the magnitude directly. On the installed MATLAB R2026b the filter extends the nearest border values, filters in the frequency domain, then returns the slice at the input size. [Gabor filter parameters](https://www.mathworks.com/help/images/ref/gabor.html) · [Magnitude and phase responses](https://www.mathworks.com/help/images/ref/imgaborfilt.html)

The 12 planes use wavelengths `4, 8, 16` inside each ascending orientation `0, 45, 90, 135`. For example, channel 2 is `[8,0]` and channel 8 is `[8,90]`. Calibration and detection both use `extractGaborFeatures` with the same preprocessing. Magnitudes retain their filter scales.

For a fabric and a channel, normal development pixels contribute `sum(x)`, `sum(x.^2)`, and `N`. The algorithm holds one image's feature stack at a time and calculates `mu = sum(x)/N` and population `sigma = sqrt(max(sum(x.^2)/N - mu^2,0))`. The maximum with zero protects against negative variance from roundoff. Every original image pixel contributes, including the background if it occurs in a reference image.

`detectGabor` checks the reference channel count, settings, order, and preprocessing before comparing each pixel and channel to normal texture. It uses `Z = abs(F-mu)/max(sigma,1e-6)`, then `score = sqrt(sum(Z.^2)/K)` across the K channels. Combining these deviations lets several orientation and wavelength responses contribute to a single score. The RMS is a project-specific score with no standard-normal interpretation. The provisional mask threshold is strictly `score > 3`. The shared morphology is applied once outside this function.

**Hand calculation** — Given two channel magnitudes `[5,8]`, normal means `[2,4]`, and deviations `[2,2]`, the standardized magnitudes are 1.5 and 2. RMS is `sqrt((1.5^2 + 2^2)/2) ≈ 1.768`, below 3. For zero and near-zero standard deviations the numerical floor is 0.000001 in magnitude units. It is independent of the score threshold.

### Reference and validation

The method-specific MAT-file variable is `gaborReference`. Each element has a textual `fabricType` and a nested `gabor` with `mean`, `std`, `wavelengthsPx`, `orientationsDeg`, `filterPairs`, `referenceImageIds`, `referenceImageCount`, `pixelCount`, and `preprocessing`. Select one fabric element before calling `detectGabor`. This layout lets Duhan develop a separate GLCM reference field and coordinate on the shared fabric key and development-only provenance. [Reference field details](../README.md#p04-gabor-detection-and-calibration)

Two real MATLAB R2026b calibration runs took **78.356 s** and **76.923 s** from function entry through MAT-file save, including image reads. The loaded numeric values and provenance matched exactly. The seven fabrics each contributed 12 normal development images, totaling 84, and every provenance ID matched the normal development manifest subset. Each channel pooled 12,582,912 pixels per fabric. All 84 channel pairs of mean and standard deviation were finite, with no standard deviation at or below the numerical floor.

| Fabric | Mean range across 12 channels | Population standard deviation range |
| --- | ---: | ---: |
| `00` | 0.227023–2.630623 | 0.113742–4.320611 |
| `01` | 0.113322–3.012635 | 0.063986–3.548476 |
| `02` | 0.105176–2.597773 | 0.055168–2.836726 |
| `03` | 0.243105–2.808900 | 0.121161–4.129710 |
| `04` | 0.145329–3.319351 | 0.094549–5.730408 |
| `05` | 0.113734–2.728483 | 0.073147–2.888041 |
| `06` | 0.090299–6.794206 | 0.050472–4.674113 |

A 256 × 4096 × 12 double magnitude stack occupies 96 MiB. Frequency-domain work arrays use additional memory. Per-image processing prevents a stack from all 84 images being held at once. MATLAB Code Analyzer returned zero findings on the four P04 files. `testGabor()`, `testMetrics()`, and `testDetection()` passed. The Gabor tests covered orientation, channel ordering, flat responses, shape, hand-calculated RMS, zero and near-zero variance, configuration compatibility, and the response to a synthetic disruption. A separate fixture checked pooled statistics, repeated calibration, fabric separation, missing data, and filtering out test and defective rows whose image paths deliberately did not exist.

### Development comparison

| Image | GT px | Baseline TP / FP raw → clean | Gabor TP / FP raw → clean |
| --- | ---: | --- | --- |
| `0025_019_02` | 9 | 9 / 141,737 → 9 / 16,641 | 0 / 65,710 → 0 / 64,090 |
| `0073_010_03` | 4,796 | 1,242 / 254,292 → 33 / 14,895 | 0 / 4,593 → 0 / 4,450 |
| `0001_000_02` | 0 | 0 / 43,058 → 0 / 7,749 | 0 / 6,493 → 0 / 6,440 |
| `0001_000_03` | 0 | 0 / 243,368 → 0 / 12,437 | 0 / 5,366 → 0 / 5,298 |

Gabor missed both annotated defects already in the raw masks. Morphology removed some Gabor false positives and did not cause those misses. On the two normal images, Gabor marked fewer pixels than baseline. Those normal images participated in calibration, limiting the interpretation to this functional check. The plots show a strong response at the fabric/background transition in `0073_010_03` and edge responses near the nine-pixel example. The ignored CSV contains 16 method/stage rows with counts, areas, metrics, and runtime. Gabor's cleaned path took about 0.94–1.04 s per example and baseline's about 0.03–0.13 s. These elapsed times include area analysis, so a fragmented raw mask can take longer to measure than its cleaned counterpart.

Gabor depends on illumination, weave, filter wavelength and direction, and a correctly matched fabric reference. A full-image reference can include background. The filter envelope can spread responses around small or thin defects, and shared cleanup can remove small predictions. The full frame and provisional settings were retained. Fabric `05` has no defective test example, source roll IDs are unavailable, and pixel accuracy can hide small-defect misses. [Reproduction commands](../README.md#repeat-the-p04-development-comparison)

### MATLAB functions used in P04

| Function | Input, output, and reason | Example and limitation |
| --- | --- | --- |
| `gabor`, `imgaborfilt` | Construct wavelength/orientation filters and return magnitude planes when applied to gray pixels. | `mag = imgaborfilt(I,gabor(8,0))`. One filter responds strongly only to a range of frequencies and directions. |
| `ndgrid`, `sortrows`, `reshape` | Make parameter combinations, order filters by orientation and wavelength, and shape configuration vectors or test planes without changing element order. | `[w,o] = ndgrid([4 8],[0 90])` gives four pairs. Reordering channels without changing reference statistics would compare the wrong filters. |
| `sum`, `mean`, `std` | Sum image samples for pooled moments. The test fixture also computes sample-array means and population deviations. | `std([0 4],1)` is 2. Dividing by the number of images would weight unequal image sizes differently from pooling pixels. |
| `abs`, `max`, `sqrt` | Calculate a deviation magnitude, apply a denominator floor or variance bound, and recover standard deviation or RMS. | `sqrt(mean([1.5 2].^2))` gives about 1.768. A floor prevents division by zero but does not validate the model. |
| `zeros`, `size` | Allocate double accumulators, and get image dimensions for the score map. | `zeros(size(I))` starts one H-by-W array. Keeping all filter planes costs more than one such array. |
| `save`, `load` | Write the named reference struct to a MAT-file and restore it for use by the detector. | `S = load(file,'gaborReference')`. Loading a file alone does not verify its channel order. |
| `tic`, `toc` | Return a timer handle and elapsed seconds for calibration or detection stages. | `timer = tic; elapsed = toc(timer);` includes work between the two calls. Warmup and machine load can affect times. |
| `assert`, `validateattributes` | Fail on unmet test expectations or invalid numeric types, sizes, or ranges. | `assert(islogical(mask))` checks the output type. Passing a contract check does not establish detection quality. |

Zeynep specified P04 and its calibration constraints. Codex assisted with implementation, source verification, tests, runs, figure inspection, and documentation. [References](references.md)

## 2026-12-07 — P04-R Gabor development revision

### Initial review and controlled comparison

The original filter order, magnitude extraction, finite reference checks, replicated filtering boundary, and RMS formula were consistent with the P04 contract. The original full-image model includes non-fabric pixels, and a strong fabric-to-background transition can spread through a filter neighborhood. Lower thresholds, different channel reductions, lighter blur, and gentler morphology can change what is detected, so their effects were measured separately.

Before changing the code, the original configuration, original 84-image reference, and a fair 56-image reference were archived in the ignored `original_protocol.mat`. The original algorithm was run on the fixed 91-image evaluation set and its raw and cleaned metrics were saved in `p04_original_metrics.csv`. For each fabric, IDs were sorted and seed 42 selected 8 normal calibration images and 4 separate normal evaluation images. The evaluation set also contained all 63 defective development images. The experiment writes the exact IDs and roles to `development_protocol.csv`. Neither calibration group included defective images. The held-out test images and annotations were outside all runs.

### ROI and reference compatibility

`detectFabricROI(I,cfg)` checks only long uniform plateaus connected to an image side. It checks a column's standard deviation (at most 0.002) and distance of its mean from the side's mean (at most 0.003) on the unit intensity scale. A plateau must span at least eight columns and 2% of the width. The subsequent context must show texture (standard deviation at least 0.02) and a mean contrast of at least 0.08. More than half-frame exclusion is rejected. This keeps uncertain strips, interior defects, and the transition column. The output is a full-size logical mask.

Full-image and ROI references pool the same magnitude features from the same normal IDs, with the ROI policy limiting which pixels enter the mean and population standard deviation. `pixelCount` is the number of valid pixels per channel, and `roiPolicy` records the rule. Old references without this field can be used in full-image mode. ROI-mode detection requires a matching ROI reference. Filter wavelength, orientation, channel order, and preprocessing checks still apply.

Filters continue to use their original full-frame replicated boundaries. The experiment counts false positives in the first or last 16 *retained* columns next to an excluded plateau to investigate response spill. This band is diagnostic and does not remove predictions. With the candidate ROI active, the score is computed for the full image, and the raw and cleaned predictions are intersected with the ROI. The original full-size ground truth and metric denominators are preserved. Any excluded annotated pixels therefore remain false negatives.

At sigma 0.8 the ROI excluded some image area in 54 of 91 evaluation images. The mean excluded image area was 10.014%, so mean retained area was 89.986%. All 83,711 annotated pixels were retained across the 63 defective images, including the selvage defect subset. The same annotation coverage was checked with Gaussian off and sigma 0.5. The RMS-3 diagnostic counted 138,529 false-positive pixels within 221,184 retained transition-band pixels. The stage kept full-frame filtering and avoided an additional exclusion margin.

Each full-image reference used 8,388,608 pixels per channel. The ROI counts for fabrics 00 to 06 were 6,027,008, 7,523,072, 7,903,232, 6,263,808, 8,388,608, 7,969,024 and 8,388,608. The largest relative change in a mean was 28.4% and in a standard deviation was 64.2%, both for fabric 03. Fabrics 04 and 06 had identical full and ROI calibration statistics. The reference-and-mask trials measure the combined effect of ROI statistics and prediction suppression. [Output locations and commands](../README.md#p04-r-gabor-development-revision)

On this machine the internal 56-image full and ROI calibrations took 62.044 and 59.355 seconds with the original Gaussian setting. The revised preprocessing calibrations took 58.945 seconds with Gaussian off and 59.020 seconds at sigma 0.5. Recalibrating the finer bank took 45.289 seconds. At 256 × 4096 pixels, 12 double feature planes use 96 MiB and the first screen can cache six 8 MiB score maps for one image. FFT work arrays also use memory. Threshold and morphology trials reuse these scores before advancing to the next image.

A separate filter diagnostic replaced only the excluded side strip with copies of the first retained fabric column. The mean magnitude across the 12 channels in the first 16 retained columns went from 4.63060 to 4.63427 for `0002_002_00`, from 5.99170 to 5.99931 for `0073_010_03`, and from 4.31583 to 4.32127 for `0001_000_01`. This extension did not suppress responses in these three examples and was left out of calibration and detection. The per-channel measurements are in `boundary_feature_diagnostic.csv`. This diagnostic measures filter responses in magnitude units, without mixing a changed signal with an incompatible calibrated reference.

To repeat the feature diagnostic after adding `src` and `config` to the MATLAB path, read the manifest as strings and select the three IDs only from `dev`.

```matlab
cfg = defaultConfig();
T = readtable(fullfile('dataset','manifest.csv'),'TextType','string');
D = T(T.split == "dev",:);
for id = ["0002_002_00","0073_010_03","0001_000_01"]
    row = D(D.image_id == id,:);
    assert(height(row) == 1);
    I = preprocessImage(imread(row.image_path),cfg);
    x = find(any(detectFabricROI(I,cfg),1));
    J = I;
    J(:,1:x(1)-1) = repmat(I(:,x(1)),1,x(1)-1);
    if x(end) < size(I,2)
        J(:,x(end)+1:end) = repmat(I(:,x(end)),1,size(I,2)-x(end));
    end
    A = extractGaborFeatures(I,cfg);
    B = extractGaborFeatures(J,cfg);
    band = x(1):x(1)+15;
    disp([squeeze(mean(A(:,band,:),[1 2])),squeeze(mean(B(:,band,:),[1 2]))])
end
```

### Scoring and selection

`gaborAnomalyScore` uses `Z = abs(F - mean) / max(std, 1e-6)`. RMS is `sqrt(sum(Z.^2)/K)`, maximum is `max(Z)`, and mean is `sum(Z)/K`. Maximum keeps a strong directional response and can amplify a noisy channel. Mean is less affected by extremes and can dilute a defect visible in only one orientation. RMS gives more weight to large deviations than mean while still combining all channels. For `Z = [1 2 5]`, the scores are `sqrt(10)`, `5`, and `8/3` respectively. A threshold of 3 gives different decisions.

The screen compares full versus ROI reference/prediction, then all three aggregations on `[0.5 1 1.5 2 2.5 3 4 5]`. Raw predictions isolate these choices from morphology. Candidate Gaussian settings (off, sigma 0.5, sigma 0.8) each use their own compatible calibration. Cleanup then compares `[1 2 20]`, `[0 0 0]`, `[0 1 0]`, `[0 1 5]`, and `[0 2 0]` as opening radius, closing radius, and area minimum. If localization remains weak (macro F1 below 0.12), the stage checks a finer `[2 4 8]` bank with fresh calibration and the selected preprocessing and morphology.

Normal false-positive rate is pooled `FP/(FP+TN)` over the 28 separate normals. Candidates at or below 2% are ranked by defective-image macro F1, then macro IoU, then lower normal false positives. An ROI is eligible with at most 0.25% pooled annotation loss and no fully excluded annotation. If a stage has no qualifying candidate, the lowest normal false-positive candidate is carried forward for investigation. Recommending the revised configuration additionally requires an absolute macro F1 gain of at least 0.005 over original cleaned, no macro IoU decrease, and the same safety limits. Micro metrics pool all 91 masks; macro means use only defined defective-image scores. Candidate timings include preprocessing, feature extraction, scoring, thresholding, and cleanup. Calibration, I/O, figures, and metrics are timed separately or excluded.

Seventeen source annotations have fewer than 20 pixels and the smallest has nine. A thin defect can have a large total annotated area and still be broken into small predicted components by opening. On `0073_010_03`, the P06 baseline lost true positives from 1,242 to 33 after cleanup. The new trials keep these checks at full-frame resolution. Fabric 05 has no defective test example, and the missing source-roll identifiers still limit how confidently related normal and defective excerpts can be separated. High background accuracy can hide a complete miss.

### Measured development results

At RMS threshold 3 with Gaussian sigma 0.8 and no cleanup, the combined ROI reference and mask reduced normal false positives from 0.517% to 0.453%. Macro F1 was 0.00775 for full-frame reference and 0.00772 for ROI. The ROI alone therefore gave little localization benefit at the original threshold. The grouped threshold sweep returned the following best eligible raw candidates. All six selected 5 within the tested range.

| Reference and mask policy | Aggregation | Macro F1 | Macro IoU | Normal FP % |
| --- | --- | ---: | ---: | ---: |
| Full image | RMS | 0.01722 | 0.00950 | 0.20155 |
| Full image | Max | 0.01006 | 0.00556 | 1.58921 |
| Full image | Mean | 0.05202 | 0.03614 | 0.01837 |
| Fabric ROI | RMS | 0.01812 | 0.01005 | 0.19042 |
| Fabric ROI | Max | 0.01149 | 0.00647 | 1.34202 |
| Fabric ROI | Mean | 0.05245 | 0.03659 | 0.01800 |

With ROI and mean aggregation, moving the raw threshold from 0.5 to 1.5, 3, and 5 changed macro F1 from 0.00346 to 0.01339, 0.02188, and 0.05245. Normal FP rates were 80.717%, 0.975%, 0.189%, and 0.018% respectively. Threshold 5 is the highest tested value and remains a development choice.

With ROI and mean at 5, the best raw macro F1 was 0.05260 with Gaussian disabled, 0.05255 with sigma 0.5, and 0.05245 with sigma 0.8. The differences were small. With Gaussian disabled, macro F1 for original, disabled, gentle, small-region, and closing-only cleanup was 0.05307, 0.05260, 0.05271, 0.05267, and 0.05276. Original cleanup removed 3,009 false positives and 43 true-positive pixels from the revised raw predictions across the evaluation set. The finer `[2 4 8]` bank reached macro F1 0.03911 at threshold 4 with identical ROI, preprocessing, and cleanup. It reduced average processing time to about 0.75 s but preserved none of the three named missed annotations. The selected bank stays at `[4 8 16]`. Local energy was left out of this staged comparison so the measured changes use the same magnitude representation.

| Gabor mode | Micro precision | Micro recall | Micro F1 | Micro IoU | Defect macro F1 | Defect macro IoU | Normal FP % | Mean seconds |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Original raw | 0.00309 | 0.20135 | 0.00610 | 0.00306 | 0.00775 | 0.00420 | 0.51666 | 0.998 |
| Original cleaned | 0.00298 | 0.19297 | 0.00587 | 0.00294 | 0.00725 | 0.00389 | 0.49639 | 1.004 |
| Revised raw | 0.18333 | 0.08578 | 0.11688 | 0.06207 | 0.05260 | 0.03678 | 0.01350 | 0.957 |
| Revised cleaned | 0.19764 | 0.08527 | 0.11914 | 0.06334 | 0.05307 | 0.03727 | 0.00957 | 0.960 |

Both macro scores used all 63 defective images; each micro score pooled all 91 images. The original cleaned pooled counts were TP 16,154, FP 5,405,205, FN 67,557, TN 89,854,700. The revised cleaned counts were TP 7,138, FP 28,979, FN 76,573, TN 95,230,926. The revised cleaned mode had any overlap on **6 of 63** defective images, all in fabric 02, versus **18 of 63** for original cleaned. Its best example, `0014_006_02`, had IoU 0.50337 with 1,419 TP and 1,315 FP. The three named difficult examples still had zero overlap in both modes. The revised candidate improves the declared localization and false-positive criteria, with lower recall and narrower fabric coverage as the tradeoff.

The saved development recommendation enables the ROI, uses mean aggregation at threshold 5, disables Gaussian smoothing, and keeps wavelengths `[4 8 16]`, orientations `[0 45 90 135]`, and cleanup `[1 2 20]`. Load its matching internal reference with `selectedCfg` and keep it scoped to Gabor. The original P04 defaults and saved all-normal reference remain available. These development results support integrating the optional mode for further study. They do not establish reliable coverage across the seven fabrics.

MATLAB R2026b reported zero Code Analyzer findings for all nine new or changed MATLAB files. `testFabricROI()`, `testGabor()`, `testMetrics()`, `testDetection()`, and `testDatasetPreparation()` passed. The original raw and cleaned confusion counts matched the pre-revision archive for all 91 evaluation images. The preprocessing-specific ROI coverage check reported zero annotation loss in every Gaussian setting.

### MATLAB operations

| Operation | Input, output, and reason | Example and limitation |
| --- | --- | --- |
| `mean`, `std`, `find` | Summarize image columns and find the first column departing from a side plateau. | `find(std(I,0,1)>0.002,1)` returns the first varied column. Texture alone cannot identify material boundaries. |
| `sortrows`, `rng`, `randperm` | Sort manifest rows and generate a seeded random ordering of normal IDs within each fabric. | `rng(42,'twister'); randperm(12)` gives a reproducible permutation for fixed inputs. The internal split does not provide source-roll separation. |
| `nnz`, `&`, `~` | Count selected pixels, intersect masks at matching coordinates, and complement a logical mask. | `nnz(gt & ~roi)` measures lost annotation, with no role in finding the ROI. |
| `max`, `sqrt`, `sum` | Reduce per-channel deviation stacks or bound low divisors. | `sqrt(sum([1 2 5].^2)/3)` computes an RMS. The same numeric threshold has different meaning after changing the aggregation. |
| `tic`, `toc`, `writetable` | Time processing stages and write diagnostic or evaluation tables. | `writetable(summary,file)` stores per-candidate results. Timing depends on the host and excludes reading the source PNG for detector comparisons. |

## Entry template

- Date and topic
- Goal, change, and relevant files or commits
- Configuration, fabric type, image IDs or split, and reference source where applicable
- Verification, observed results, and links to evidence
- Failure cases, open questions, and follow-up
