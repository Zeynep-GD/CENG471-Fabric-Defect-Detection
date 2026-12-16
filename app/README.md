# Fabric defect GUI

Requires MATLAB R2026b with Image Processing Toolbox. From the repository root:

```matlab
addpath('app');
app = fabricDefectApp();
```

Select a development image or open an external file, then click **Run** or **Compare all**. Use **Zoom in** / **Zoom out** and drag an image to pan. **Reset zoom** restores the full view.

All four methods use fabric-specific calibration from the same eight development normals per fabric. The required ROI control stays enabled and locked. Baseline uses a calibrated residual, Gabor uses 12-channel RMS, GLCM uses 12×12 windows and Improved uses DualStrict plus marginAB. Versioned references are cached in `results/calibration`. See the [current protocol](../docs/FINAL_PROTOCOL.md).

Use grayscale uint8 development scans. Unknown external fabrics have no calibrated method. Held-out paths and byte-identical copies are blocked. Reference images are marked because their results are optimistic.

To inspect the dev results and known misses, see the [Turkish tutorial](../docs/DEV_CANDIDATES_TR.md). For the seed-42 GUI regression, run `addpath('tests'); testGuiDevCandidates` from the root with prepared dev images. Run legacy GUI tests with synthetic data via `addpath('audit'); checkHandover(true)`.
