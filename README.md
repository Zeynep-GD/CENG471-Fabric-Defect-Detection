# Fabric Defect Detection and Area Analysis Using Classical Image Processing Techniques

CENG471 Introduction to Image Processing · Group ID17 · Fall 2026–2027

**Team:** Zeynep Gerçekdoğan and Duhan Demir

The project detects defects in woven fabric scans with classical image processing in MATLAB. It produces a binary defect mask, locates the defective regions, measures their area in pixels, and scores the masks against ground truth annotations. Four detectors are compared on the AITEX Fabric Image Database (AFID). No machine learning model is trained.

## Methods

Every detector uses the same fabric region of interest (ROI) and fabric-specific thresholds calibrated from eight defect-free development images per fabric.

| Method | Version | Approach |
| --- | --- | --- |
| Baseline | `baseline_cal20` | Absolute difference from a 31×31 local mean, followed by morphological opening and closing. |
| Gabor | `gabor_cal6` | RMS deviation over 12 Gabor magnitude channels (3 wavelengths × 4 orientations). |
| GLCM | `glcm_smallWindow` | Largest deviation of contrast, correlation, energy and homogeneity in 12×12 windows. |
| Improved | `improved_marginAB` | Fourier weave suppression fused with Difference of Gaussians, a check for breaks in the weave repeat, and local boundary refinement. |

Exact settings are in the [evaluation protocol](docs/FINAL_PROTOCOL.md).

## Requirements

- MATLAB R2026b, the version used for all results
- Image Processing Toolbox
- A MATLAB desktop session for the GUI

## Setup

1. Clone the repository and open its root as MATLAB's **Current Folder**.
2. Download the three AFID archives from the [official AITEX page](https://www.aitex.es/afid/). The images are not included here because their redistribution terms were not verified.
3. Extract the PNG files directly into these folders, without subfolders:

   | Folder | Content |
   | --- | --- |
   | `dataset/defective/` | Defective fabric images |
   | `dataset/non_defective/` | Defect-free fabric images |
   | `dataset/ground_truth/` | Annotation masks |

4. Create and check the binary masks:

   ```matlab
   addpath('experiments')
   prepareDataset();            % writes diagnostics to results/figures/
   prepareDataset('approved');  % writes 104 masks to dataset/ground_truth_binary/
   ```

   The second command also checks the local files against the supplied `dataset/manifest.csv`. See the [dataset notes](dataset/README.md) for counts, exclusions and the split.

## Running

Process one image and show the result:

```matlab
main                                               % first defective development image, Improved
main('dataset/defective/0102_010_03.png','gabor')  % baseline, gabor, glcm or improved
```

Open the GUI:

```matlab
addpath('app')
fabricDefectApp
```

1. Choose an image from the list. **Filter** and **Fabric** narrow it. Images marked `[reference]` were used for calibration, so their results are optimistic.
2. Choose a **Method** and click **Run**, or click **Compare all** to see the four methods together.
3. Read the area, region count, precision, recall, F1 and IoU in the table. In the ground truth comparison green is correct, red is a false alarm and blue is a missed pixel.
4. Use the zoom buttons or **Open full figure** for a closer look.

The first run of each method builds its calibration from the development images and stores it in `results/calibration/`. Later runs load it. The GUI opens development images only and refuses held-out test images. External images without a known fabric type have no calibrated reference.

Run the tests:

```matlab
addpath('tests')
runTests                % synthetic data, no dataset needed
runTests(true)          % also clicks through the GUI
testSelectedGui         % GUI, main and runDetection agree on 7 development images
testDevelopmentResults  % reproduces results/development for all four methods
```

## Results

The 244 accepted images were split once with seed 42 into 147 development and 97 held-out test images. Methods and settings were chosen on the development images. The held-out test was run once, on 16 December 2026, after the settings were frozen.

**Held-out test (41 defective, 56 normal images)**

| Method | Image accuracy | Defective images with an alarm | Defects overlapped | Normal images with an alarm | IoU ≥ 0.50 | Micro F1 | Macro F1 | Area MAE (px) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Baseline | 86.6% | 30/41 | 27/41 | 2/56 | 3/41 | 0.056 | 0.194 | 7834 |
| Gabor | 67.0% | 19/41 | 10/41 | 10/56 | 0/41 | 0.097 | 0.039 | 9691 |
| GLCM | 71.1% | 19/41 | 9/41 | 6/56 | 0/41 | 0.085 | 0.045 | 8812 |
| Improved | 92.8% | 37/41 | 35/41 | 3/56 | 13/41 | 0.238 | 0.453 | 7349 |

On the 91 development evaluation images, Improved reached a micro F1 of 0.640 and an area MAE of 415 px. Full tables are in [results](results/README.md).

`evaluateFinal` refuses a second held-out run while `results/final/test_20261216_164347/` exists. Keep that folder.

## Limitations

- Pixel overlap and area accuracy were much lower on the held-out images than on the development images. Image `0080_036_01` holds about 58% of all held-out defect pixels and dominates the pixel totals.
- The fabric type must be known, and each fabric needs defect-free images for calibration.
- Improved finds most small spots, but it covers large defects only partly and overlaps creases and cut-selvage defects poorly or not at all.
- Fabric `05` has no defective test image, and several defect types have only one or two.
- Source roll identifiers were unavailable, so images from one roll may appear in both splits.

## Project structure

| Path | Content |
| --- | --- |
| `main.m` | Command line entry point |
| `app/` | GUI |
| `config/` | Shared settings |
| `src/` | Preprocessing, features, scoring, mask cleanup, area analysis, metrics and figures |
| `experiments/` | Dataset preparation, calibration and the final evaluator |
| `experiments/dev14/`, `experiments/step*/` | ROI and Improved detector functions. The folder names come from the development steps and were kept so that the code matches the frozen evaluation commit. |
| `dataset/` | Manifest, exclusions, calibration image list and dataset notes |
| `results/` | Recorded development and held-out results |
| `tests/` | Test suite |
| `docs/` | Evaluation protocol, contributions, references and report |

## Documentation and references

[Evaluation protocol](docs/FINAL_PROTOCOL.md) · [Individual contributions and AI assistance](docs/contributions.md) · [Full reference list](docs/references.md)

1. J. Silvestre-Blanes et al., "A Public Fabric Database for Defect Detection Methods and Results," *AUTEX Research Journal*, 19(4), 363–374, 2019. [doi:10.2478/aut-2019-0035](https://doi.org/10.2478/aut-2019-0035)
2. R. M. Haralick, K. Shanmugam and I. Dinstein, "Textural Features for Image Classification," *IEEE Transactions on Systems, Man, and Cybernetics*, 3(6), 610–621, 1973. [doi:10.1109/TSMC.1973.4309314](https://doi.org/10.1109/TSMC.1973.4309314)
3. A. K. Jain and F. Farrokhnia, "Unsupervised Texture Segmentation Using Gabor Filters," *Pattern Recognition*, 24(12), 1167–1186, 1991. [doi:10.1016/0031-3203(91)90143-S](https://doi.org/10.1016/0031-3203(91)90143-S)
4. D. Marr and E. Hildreth, "Theory of Edge Detection," *Proceedings of the Royal Society of London B*, 207, 187–217, 1980.
