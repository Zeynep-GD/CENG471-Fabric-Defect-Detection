# AITEX Fabric Image Database (AFID)

The official description reports 245 fabric images, including 105 defective and 140 defect-free images, across seven fabric types at 4096 × 256 pixels. See the local audit below for the installed copy. [Official AITEX source](https://www.aitex.es/afid/)

Silvestre-Blanes, J., Albero-Albero, T., Miralles, I., Pérez-Llorens, R., and Moreno, J. (2019). *A Public Fabric Database for Defect Detection Methods and Results*. AUTEX Research Journal, 19(4), 363–374. [DOI 10.2478/aut-2019-0035](https://doi.org/10.2478/aut-2019-0035)

## Local file placement

For a new checkout, create the folders using the [root README instructions](../README.md#matlab-environment-and-local-setup). Obtain the three archives from the official AITEX page. Extract the PNG files directly into the matching folders, with no nested archive directory. Use the same archive contents on both computers and preserve the original filenames and image data.

| Directory | Archive | Files |
| --- | --- | --- |
| `dataset/defective/` | `defect_images.zip` | Defective fabric images. |
| `dataset/non_defective/` | `nodefect_images.zip` | Defect-free fabric images. |
| `dataset/ground_truth/` | `mask_images.zip` | Pixel-level annotations for defective images. |
| `dataset/ground_truth_binary/` | Generated locally | One logical PNG per accepted defective image after visual approval. |

AITEX requests a citation to the dataset paper. A license covering the raw images and masks was not verified from the sources consulted. Keep the PNGs and ZIP archives out of Git and confirm usage and redistribution terms with AITEX before sharing the raw files.

## Local audit

MATLAB R2026b decoded 247 images and 107 masks. All were 8-bit grayscale PNGs. The image and mask for `0094_027_05` are both 3796 × 256 pixels. The other 246 images and 106 masks are 4096 × 256 pixels. Image alpha channels, where present, were fully opaque. The audit found no duplicate full image IDs or exact duplicate decoded image content.

| Fabric code from filename | Defective | In defect-free directory |
| --- | ---: | ---: |
| `00` | 7 | 20 |
| `01` | 12 | 21 |
| `02` | 38 | 20 |
| `03` | 31 | 20 |
| `04` | 10 | 20 |
| `05` | 1 | 20 |
| `06` | 6 | 20 |
| `08` | 1 | 0 |
| **Total** | **106** | **141** |

| Defect code | Defect type | Count |
| --- | --- | ---: |
| `002` | Broken end | 9 |
| `006` | Broken yarn | 8 |
| `010` | Broken pick | 10 |
| `016` | Weft curling | 3 |
| `019` | Fuzzy ball | 39 |
| `022` | Cut selvage | 9 |
| `023` | Crease | 5 |
| `025` | Warp ball | 6 |
| `027` | Knots | 1 |
| `029` | Contamination | 1 |
| `030` | Nep | 14 |
| `036` | Weft crack | 1 |

### Validation findings

Expected names are `nnnn_ddd_ff.png` for images and `nnnn_ddd_ff_mask.png` for masks. The tokens encode the image number, defect code, and fabric code. `000` is the expected defect-free code. The full stem is the image ID.

- The defect-free folder contains 140 standard `000` names plus `0018_00_01.png`. The standard `0018_000_01.png` also exists. The decoded pixel arrays differ.
- There are 103 exact image-mask filename matches, all with matching dimensions. The images `0044_019_04.png` and `0097_030_03.png` each have two dimension-matched files ending in `_mask1.png` and `_mask2.png`. They have no standard `_mask.png`. The image `0100_025_08.png` has no mask, and fabric `08` has no defect-free image for calibration.
- The previous validator required strictly black-and-white masks. The local copy has 94 masks with intermediate intensities, including 61 without white pixels. Twelve have an alpha channel with partially opaque pixels. This explains why the earlier strict validation rejected many masks. `0106_010_03_mask.png` is entirely black, with no palette or alpha.
- P02-R found 244 candidates for the common evaluation dataset after excluding three images. These comprise 104 defective and 140 defect-free images. All 107 paired source annotations match their images in width and height, including numbered components and the entirely black annotation. The candidate for `0094_027_05` keeps its 3796 × 256 dimensions.

### Candidate annotation policy

The official documentation describes a black background and white defect regions. It gives no conversion rule for intermediate values or alpha. The local audit found zero-valued background in all 106 nonempty source masks, with 9 to 233,499 positive pixels per source mask. No local source mask used an indexed palette. The candidate rule for this copy is `gray > 0`. Code checks the palette or channel representation before applying this rule. [Official AFID description](https://www.aitex.es/afid/)

For the 12 alpha masks, alpha ranged from 26 to 255 across the files. No pixel was fully transparent, and partial opacity sometimes occurred on zero-gray background. Alpha therefore leaves the candidate foreground unchanged in this copy. The implementation applies `(gray > 0) & (alpha > 0)` only if zero-gray background is consistently fully transparent. An ambiguous alpha-only annotation or inconsistent transparency blocks preparation.

The numbered masks are inspected individually before taking a pixelwise logical OR. The candidates for `0044_019_04` and `0097_030_03` have 82 and 86 foreground pixels respectively. The audit saves raw-mask statistics in `results/figures/afid_annotation_qc/mask_audit.csv` and diagnostic PNGs in the same directory. These show the fabric, raw mask, alpha when available, candidate, overlay, and grayscale histogram. For numbered masks, the overlay shows the OR union. Review the high-area `0080_036_01` example as well as ordinary, grayscale, alpha, and numbered examples.

The local audit and the synthetic tests have run. Zeynep and Duhan still need to record their visual review of the candidate foreground before finalization. There are currently zero canonical masks and no AFID manifest or partitions.

### Exclusions

`exclusions.csv` uses `image_id,reason`; the ID is the filename stem without `.png`.

| Original image | Reason |
| --- | --- |
| `dataset/defective/0100_025_08.png` | Missing annotation and no defect-free image for fabric `08`. |
| `dataset/defective/0106_010_03.png` | All-black annotation with neither a palette nor an alpha channel. |
| `dataset/non_defective/0018_00_01.png` | Nonstandard name and unverified defect-free identity. The separate standard image is retained. |

Candidate distribution by fabric (defective / defect-free) is `00` 7/20, `01` 12/20, `02` 38/20, `03` 30/20, `04` 10/20, `05` 1/20, and `06` 6/20. Every candidate fabric has 20 defect-free originals available for partitioning. No development reference membership has been assigned yet.

## Planned manifest

After validation and recorded visual approval, `prepareDataset('approved')` writes the trackable `dataset/manifest.csv` with one row per accepted original image, sorted by full image ID.

```csv
image_id,image_path,mask_path,fabric_type,is_defective,split
```

| Column | Meaning |
| --- | --- |
| `image_id` | Full original filename stem, including leading zeros. |
| `image_path` | Path to the image relative to the repository root, with forward slashes. |
| `mask_path` | Path to a canonical binary PNG under `dataset/ground_truth_binary/`, or empty for a verified defect-free image. |
| `fabric_type` | Verified fabric type identifier. |
| `is_defective` | Defect label, stored as `1` or `0`. |
| `split` | `dev` for development or `test` for held-out evaluation. |

Ground truth masks are used for pixel-level evaluation and optional visualization. Generated PNGs are read back as logical arrays and checked against the candidate pixels and dimensions. For a verified defect-free image, use an all-false ground truth mask of the original height and width during evaluation. Ground truth masks must never be used as inputs to the detectors.

The split uses seed `42` and targets 60% development and 40% test within each fabric and defect-status group. Sorted paths, MATLAB's Twister generator, and `randperm` make assignment reproducible. Exact copies of decoded images with the same labels stay together. A one-group stratum stays in development. Larger strata are split as close to the target image count as the groups allow. Source roll identifiers were unavailable in the local files, so the split cannot account for related images from the same roll. Build texture references from defect-free development images and reserve the test data for evaluation after settings are fixed.

## Run and inspect

From the repository root in MATLAB, run the audit. It writes the diagnostic files and exclusion CSV and leaves partitioning pending.

```matlab
addpath(fullfile(pwd, 'experiments'));
prepareDataset();
```

After the team records its visual approval of the candidate policy on the same dataset, run the approved mode.

```matlab
manifest = prepareDataset('approved');
disp(groupsummary(manifest, {'fabric_type', 'is_defective', 'split'}))
```

Duhan should extract the same three archives into the listed folders, run the audit and compare the counts, exclusions, and diagnostic masks with Zeynep's copy. After approval, run the same approved command on both computers. With identical inputs and code, compare the manifest text and sorted SHA-256 hashes of the local binary PNGs. The generator verifies existing mask pixels and retains matching files. A different existing manifest or generated mask raises an error for review.

```powershell
Get-ChildItem -File dataset/ground_truth_binary/*.png | Sort-Object Name |
    ForEach-Object { "{0} {1}" -f $_.Name, (Get-FileHash -LiteralPath $_.FullName).Hash }
```

The synthetic check runs independently of the raw AFID data.

```matlab
addpath(fullfile(pwd, 'tests'));
testDatasetPreparation();
```

For later import, set text column types explicitly before calling `readtable`. This preserves fabric codes such as `01`.

```matlab
manifestPath = fullfile('dataset', 'manifest.csv');
options = detectImportOptions(manifestPath);
options = setvartype(options, ...
    {'image_id', 'image_path', 'mask_path', 'fabric_type', 'split'}, 'string');
manifest = readtable(manifestPath, options);
```

Once a validated manifest is available, display up to two defective development examples and their annotations.

```matlab
rows = find(manifest.split == "dev" & manifest.is_defective == 1, 2);
for row = rows'
    figure('Name', char(manifest.image_id(row)));
    subplot(2, 1, 1)
    imshow(char(fullfile(pwd, manifest.image_path(row))))
    title('Development image')
    subplot(2, 1, 2)
    imshow(char(fullfile(pwd, manifest.mask_path(row))))
    title('Ground truth')
end
```
