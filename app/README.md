# Fabric defect GUI

Requires MATLAB R2026b with Image Processing Toolbox. From the repository root:

```matlab
addpath('app');
app = fabricDefectApp();
```

Select a development image or open an external file, then click **Run** or **Compare all**. Use **Zoom in** / **Zoom out** and drag an image to pan. **Reset zoom** restores the full view.

The **Method** menu lists Baseline, Gabor, GLCM, and Improved. Improved uses the frozen DualStrict method and owns its fabric ROI. **Compare all** displays the four overlays and metrics. Scroll to see the full comparison.

Held-out test paths and external byte-identical copies are blocked. External images have Baseline only unless their bytes match a development image. All reference-based methods use the same eight normal images per fabric. The original methods cache their references in `results/calibration`, and Improved builds one in-memory DualStrict reference per fabric for the current app window. Reference images are marked because their results are optimistic.

To inspect the dev results and known misses, see the [Turkish tutorial](../docs/DEV_CANDIDATES_TR.md). For the seed-42 GUI regression, run `addpath('tests'); testGuiDevCandidates` from the root with prepared dev images. Run legacy GUI tests with synthetic data via `addpath('audit'); checkHandover(true)`.
