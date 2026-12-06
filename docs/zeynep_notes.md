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

## Entry template

- Date and topic
- Goal, change, and relevant files or commits
- Configuration, fabric type, image IDs or split, and reference source where applicable
- Verification, observed results, and links to evidence
- Failure cases, open questions, and follow-up
