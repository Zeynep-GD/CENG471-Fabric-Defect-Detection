# Recorded results

| Path | Content |
| --- | --- |
| `final/test_20261216_164347/` | Official held-out results: 97 images × 4 methods, run once on 16 December 2026. This folder also blocks another test run. |
| `final/freeze_record.md` | Frozen commit, approval and launch record, with the command and console logs beside it. |
| `final/posthoc_script.m` | Breakdown by defect code and size, computed from the saved results. |
| `development/` | Development results of the same four detectors: 91 images × 4 methods, seed 42. |
| `calibration/`, `figures/`, `metrics/` | Generated locally and ignored by Git. |

Each result folder holds `per_image.csv`, `summary.csv`, `summary_by_fabric.csv`, `references_thresholds.csv` and `protocol.txt` (software version, commit, settings and image IDs). In `summary.csv`, the rows with a value in `excluded` repeat the totals without that image.

Two more files in `development/` document the method selection:

- `candidate_scores.csv` compares the detector variants considered on the same 91 development images.
- `equivalence.csv` records the pixel comparison between the integrated detectors and the development versions they came from.

The files under `final/` are kept exactly as produced.
