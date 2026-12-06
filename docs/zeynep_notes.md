# Zeynep's development log

Use this template for Gabor, GLCM, texture calibration, area analysis, evaluation metrics, and experiments. Add one entry per change, investigation, or run. Put external sources in [References](references.md) and completed individual work in [Contributions](contributions.md).

## 2026-12-06 — P02 dataset preparation

- Zeynep took on P02 on the `zeynep` branch. Codex assisted with the MATLAB validator, checks, and documentation.
- The local audit decoded 106 defective images, 141 images in the defect-free folder, and 107 masks. It found 103 exact filename matches and unresolved naming, annotation, and fabric coverage issues. See the [dataset audit](../dataset/README.md#local-audit) for observed counts and filenames.
- A temporary six-image MATLAB fixture verified manifest creation, duplicate grouping, leading zeros on CSV import, repeatable output, and preservation of an existing conflicting manifest. The fixture is separate from AFID.
- The shared settings are seed 42 and a 60%/40% target. The local split and manifest are pending an agreed policy for the audit findings. There are no AFID detection or calibration results for this stage.

## 2026-12-06 — P02-R annotation review

- Zeynep specified the annotation and exclusion rules. Codex assisted with the validator revision, MATLAB runs, preview inspection, and documentation. Zeynep and Duhan still need to record their visual review.
- MATLAB audited all 107 source masks and produced nine diagnostic PNGs and a per-mask CSV. All 107 annotations matched their associated images in size, including the four numbered masks. The two OR unions contained 82 and 86 foreground pixels. The `0080_036_01` candidate covers 233,499 pixels (22.27%) along a broad dark strip, making it an important example for visual review. The raw-file inventory and SHA-256 hashes matched before and after the audit. See the [dataset audit](../dataset/README.md#local-audit).
- Three listed exceptions leave 244 candidates. The six-image synthetic fixture exercised positive-gray conversion, transparent background, rejection of alpha-only ambiguity, OR, logical-PNG readback, a repeatable 4/2 split, identifiers with leading zeros, duplicate grouping, and manifest conflict protection. The real AFID partition, masks, and manifest remain pending visual approval.

### Technical study notes for P02 and P02-R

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
| `height`, `head`, `groupsummary` | Inspect row counts, sample rows, and grouped manifest counts after the approved run. | `groupsummary(manifest,{'fabric_type','is_defective','split'})` reports group sizes. These counts are available for AFID only after the team approves the annotations. |

## Entry template

- Date and topic
- Goal, change, and relevant files or commits
- Configuration, fabric type, image IDs or split, and reference source where applicable
- Verification, observed results, and links to evidence
- Failure cases, open questions, and follow-up
