# Install and run the fabric defect detector

## Requirements

- MATLAB R2026b with Image Processing Toolbox.
- A MATLAB desktop session for figures, the GUI, and its interaction test. The GUI uses MATLAB's Java interface to check file identity.
- A local AFID dataset prepared as described below, with write access for generated masks, audit files, and calibration files.

Open the repository root as MATLAB's **Current Folder**. During development follow the [dev-only handover](../AI_HANDOVER.md) for setup and tests. The full archive preparation below reads all images and is outside the current development workflow.

```matlab
version
ver
license('test', 'image_toolbox')
which imread
which imgaborfilt
which graycomatrix
```

Confirm that `version` reports R2026b, `ver` lists Image Processing Toolbox, the license test returns `1`, and all three functions resolve.

## Obtain and prepare AFID

Obtain the three archives from the official AITEX AFID page. Create the directories below and extract the PNGs directly into the matching folders, with no nested archive folders. Use the same archive contents on both computers and preserve the original filenames and image data. The archive names below follow the dataset README. [Official AFID source](https://www.aitex.es/afid/) · [Dataset file placement](../dataset/README.md#local-file-placement)

```matlab
mkdir(fullfile('dataset', 'defective'));
mkdir(fullfile('dataset', 'non_defective'));
mkdir(fullfile('dataset', 'ground_truth'));
```

| Archive | Destination |
| --- | --- |
| `defect_images.zip` | `dataset/defective/` |
| `nodefect_images.zip` | `dataset/non_defective/` |
| `mask_images.zip` | `dataset/ground_truth/` |

Keep the PNGs and archives out of Git. Cite the AFID paper and confirm usage and redistribution terms with AITEX before sharing raw files. [AFID paper](https://doi.org/10.2478/aut-2019-0035)

Run the audit first.

```matlab
addpath(fullfile(pwd, 'experiments'));
prepareDataset();
```

Review `mask_audit.csv` and the diagnostic previews in `results/figures/afid_annotation_qc/`. Compare the counts and exclusions with the dataset README. After approving the previews, generate or verify the canonical binary masks and manifest.

```matlab
manifest = prepareDataset('approved');
disp(groupsummary(manifest, {'fabric_type', 'is_defective', 'split'}))
```

Expect 104 logical PNGs in `dataset/ground_truth_binary/` and a manifest with 244 images after three exclusions. Development contains 84 normal and 63 defective images. Test contains 56 normal and 41 defective images. Compare the per-fabric split and, when reproducing on a second checkout, the sorted mask hashes. [Dataset verification](../dataset/README.md#run-and-inspect)

## Generate references for the command line

Baseline runs directly after dataset preparation. Generate the two per-fabric texture references before using Gabor or GLCM with `main`. The default calibration uses all 12 normal development images per fabric and creates the output directory as needed.

```matlab
addpath(fullfile(pwd, 'config'), fullfile(pwd, 'src'), fullfile(pwd, 'experiments'));
gaborReference = calibrateGabor(defaultConfig());
glcmReference = calibrateGLCM(defaultConfig());
```

The functions create `results/calibration/gaborReference.mat` and `results/calibration/glcmReference.mat`, respectively, if those files are missing. Calibration preserves existing MAT-files. `main` loads the matching MAT-file and selects the reference using the image's fabric code in the manifest. The GUI manages its own caches.

## Run the single-image command

```matlab
main();
main('dataset/defective/0025_019_02.png', 'baseline');
main('dataset/defective/0025_019_02.png', 'gabor');
main('dataset/defective/0025_019_02.png', 'glcm');
```

`main()` selects the first defective development row and uses the default Baseline. For an explicit image, pass a repository-relative path. The texture methods require a matching manifest row. The command prints processing time, predicted area in pixels and as a percentage of the full image, and connected component count. It opens a figure with the source image, preprocessed image, score, raw and final masks, and overlay. If the manifest supplies a mask, it also shows ground truth, the pixel comparison, and precision, recall, F1, and IoU.

Use development images while choosing settings. After settings are frozen, a manifest test image requires the explicit third argument in `main(imagePath, method, 'allowTest')`, where `imagePath` is the repository-relative path of the selected test row and `method` is one of the names above. The CLI still prints a held-out warning.

## Use the GUI

```matlab
addpath(fullfile(pwd, 'app'));
app = fabricDefectApp();
```

1. Set **Source** to **Development dataset** to browse development images. Set **Filter** to **All**, **Defective**, or **Normal** and **Fabric** to **All** or a code from `00` to `06`. Select a row in the image list. Rows show image ID, fabric code, and label. A **[reference]** normal helped build the texture references, so its texture result is optimistic.
2. To inspect another image, select **External file** and click **Open file...**. Browse to the image and confirm the selection. The dialog offers PNG, JPEG, TIFF, BMP, GIF, and an all-files choice. The development filters and list are disabled in this mode. A file outside the dataset has Baseline available unless it is byte-identical to a development image, in which case the app recovers its fabric and ground truth. Within the dataset folder, the app accepts development image paths. Held-out images and their byte-identical copies are blocked.
3. Choose **Baseline**, **Gabor**, or **GLCM** under **Method**. Check **Fabric ROI** to restrict predictions to the detected fabric region and use the corresponding texture references. It starts unchecked. Changing this setting clears results, so run detection again.
4. Click **Run** for the selected method. The **Single Method** tab shows the original, preprocessed image, score map, final defect mask, red prediction overlay, and ground truth comparison when available. Green marks true positives, red false positives, and blue false negatives. The table shows predicted area, area percentage, region count, runtime, precision, recall, F1, and IoU. Undefined metrics and metrics without ground truth are displayed as `n/a`. A known normal development image uses an empty ground truth mask.
5. Click **Compare all** to open **Compare Methods** with the original image, ground truth, a prediction overlay per method, and one metrics row per method. The **Reason** column explains unavailable methods or failures. Click either tab to inspect its views. Read the status under the controls for progress, messages, and reference warnings.
6. Use **Zoom in** to halve the visible span around the center or **Zoom out** to double it up to the full frame. The image panels in a tab move together. Use the axes toolbar's **Pan**, **Zoom In**, and **Zoom Out** controls for local inspection. With **Pan** active, drag across an image. **Reset zoom** restores the full view in both tabs.
7. Click **Open full figure** to see the selected method's detailed figure, including raw and cleaned masks. The button becomes available when the method currently selected under **Method** has a result from **Run** or **Compare all**.

On first use of Gabor or GLCM at each ROI setting, the app builds both references using eight normal development images per fabric. Let the **Building references** dialog finish. The app caches the two settings in `results/calibration/guiReferences_full.mat` and `results/calibration/guiReferences_roi.mat`.

## Run the checks

Run these function-based checks from the repository root. They use synthetic inputs or temporary fixtures.

```matlab
addpath(fullfile(pwd, 'tests'));
testDatasetPreparation();
testDetection();
testMetrics();
testFabricROI();
testGabor();
testGLCM();
testRunDetection();
testEvaluateDev();
```

With the prepared AFID dataset installed, run the GUI checks. The first uses a hidden app and checks held-out file rejection. The second opens a window and exercises the controls with UI gestures. These checks need the local dataset, including test files for the rejection checks.

```matlab
addpath(fullfile(pwd, 'tests'));
testGui();
testGuiInteraction();
```

## Troubleshooting

| Symptom | What to check |
| --- | --- |
| MATLAB cannot find an entry point or toolbox function | Check the Current Folder, repeat the relevant `addpath` block, and check the toolbox installation and license. |
| The audit finds missing files, a dimension mismatch, or a conflicting manifest or mask | Check the flat PNG layout and original names against the dataset README. Review the audit and any reported differences against the approved copy before rerunning. |
| `main` reports a missing Gabor or GLCM reference | Run the default CLI calibration above and check that its expected MAT-file exists under `results/calibration/`. |
| A CLI reference is stale or incompatible | Move the affected MAT-file aside before recalibrating. Verify the new file was created before running `main` again. |
| `main` reports an unknown fabric or missing fabric reference | Use the exact repository-relative image path from the manifest for texture methods and check the corresponding per-fabric calibration. |
| The GUI lists no images | Set **Source** to **Development dataset** and both filters to **All**. Check that the manifest is present and follow any status or error dialog. |
| The GUI reports no texture reference for an external image | Select **Baseline** or choose a development image from the list. |
| GUI reference building fails | Check that the development calibration PNGs are readable and `results/calibration/` is writable, then try the method again. |
| The ground truth panel is blank or an overlap metric shows `n/a` | Check whether a ground truth mask is available and whether the metric's denominator is zero. For a defective dataset image, verify the manifest mask path and regenerate or verify the masks with approved preparation if needed. |
| A held-out image is rejected | Choose a development image for inspection. For frozen single-image test evaluation, use the CLI with the explicit third argument. |
