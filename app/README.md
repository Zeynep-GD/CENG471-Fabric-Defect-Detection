# Fabric defect GUI

Requires MATLAB R2026b with Image Processing Toolbox. From the repository root:

```matlab
addpath('app');
app = fabricDefectApp();
```

Select a development image or open an external file, then click **Run** or **Compare all**. Use **Zoom in** / **Zoom out** and drag an image to pan. **Reset zoom** restores the full view.

Held-out test images and byte-identical copies are blocked. External images have Baseline only unless their bytes match a development image. Gabor and GLCM use eight normal reference images per fabric. The first use of each ROI setting may take time to build its GUI cache in `results/calibration`. Reference images are marked because their results are optimistic.

To run the GUI checks, use `addpath('tests'); testGui; testGuiInteraction` from the repository root (the second one opens a window and clicks every control).
