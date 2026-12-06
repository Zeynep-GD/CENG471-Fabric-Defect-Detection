# Dataset setup

The planned dataset is the AITEX Fabric Image Database (AFID). P01 records the folder layout and manifest contract. The dataset has not been downloaded or validated as part of P01. P02 will verify the actual archive contents, image and mask counts, dimensions, licensing and usage terms, and filename mappings. [Official AITEX source](https://www.aitex.es/afid/)

## Local file placement

Create the local folders using the [root README instructions](../README.md#matlab-environment-and-local-setup). After obtaining the archives from the official source and reviewing their usage terms, extract the files and place each category in its corresponding directory. Preserve the original filenames and images so P02 can verify the mappings.

| Directory | Files |
| --- | --- |
| `dataset/defective/` | Fabric images identified as defective. |
| `dataset/non_defective/` | Fabric images identified as defect-free. |
| `dataset/ground_truth/` | Pixel-level masks for the corresponding defective images. |

These directories are Git-ignored. Check the dataset's usage and redistribution restrictions before committing or sharing any raw data.

## Planned manifest

P02 will produce the tracked `dataset/manifest.csv` with this header and one row per image.

```csv
image_id,image_path,mask_path,fabric_type,is_defective,split
```

| Column | Meaning |
| --- | --- |
| `image_id` | Unique image identifier. |
| `image_path` | Path to the image relative to the repository root. |
| `mask_path` | Path to the matching mask relative to the repository root, or empty for a verified defect-free image. |
| `fabric_type` | Verified fabric type identifier. |
| `is_defective` | Defect label for the image. |
| `split` | `dev` for development or `test` for held-out evaluation. |

Ground truth masks are used for pixel-level evaluation and optional visualization. They must match the original image dimensions and use `true` for defective pixels and `false` for normal pixels after loading. For a verified defect-free image, use an all-false ground truth mask of the original height and width during evaluation. Report a missing mask for a defective image as an error. Ground truth masks must never be used as inputs to the detectors.

Use seed `42` and target a 60% development and 40% test split by image. Keep all parts of an image in the same split. Build texture references from defect-free development images and reserve the test data for evaluation after settings are fixed.
