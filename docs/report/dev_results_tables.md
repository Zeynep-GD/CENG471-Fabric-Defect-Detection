# Development result tables (generated; test split not used)

## ROI ablation, DoG detector, seed 42, 91 images

| ROI | Micro F1 | Precision | Recall | Region recall | Normal images with alarm |
|---|---:|---:|---:|---:|---:|
| none | 0.0913 | 0.2130 | 0.0581 | 0.171 | 10/28 |
| previous ROI | 0.0690 | 0.2644 | 0.0397 | 0.171 | 0/28 |
| adaptive ROI | 0.0844 | 0.0873 | 0.0816 | 0.355 | 4/28 |

## All methods, seed 42, 63 defective + 28 normal images

| Method | Precision | Recall | F1 | IoU | Region recall | Defective images hit | Normal images with alarm |
|---|---:|---:|---:|---:|---:|---:|---:|
| baseline | 0.0161 | 0.2133 | 0.0300 | 0.0152 | 0.789 | 0.79 | 1.00 |
| gabor | 0.0030 | 0.1930 | 0.0059 | 0.0029 | 0.342 | 0.29 | 1.00 |
| glcm | 0.0000 | 0.0000 | 0.0000 | 0.0000 | 0.000 | 0.00 | 0.57 |
| improved | 0.0873 | 0.0816 | 0.0844 | 0.0441 | 0.355 | 0.32 | 0.14 |

## By defect code (defective images hit / images)

| Code | Images | GT pixels | baseline | gabor | glcm | improved |
|---|---:|---:|---:|---:|---:|---:|
| 002 | 6 | 7315 | 2/6 | 2/6 | 0/6 | 3/6 |
| 006 | 6 | 9617 | 6/6 | 6/6 | 0/6 | 6/6 |
| 010 | 5 | 59518 | 5/5 | 2/5 | 0/5 | 2/5 |
| 016 | 1 | 436 | 1/1 | 0/1 | 0/1 | 1/1 |
| 019 | 24 | 696 | 21/24 | 2/24 | 0/24 | 4/24 |
| 022 | 4 | 968 | 3/4 | 1/4 | 0/4 | 1/4 |
| 023 | 3 | 3249 | 1/3 | 3/3 | 0/3 | 0/3 |
| 025 | 3 | 64 | 3/3 | 0/3 | 0/3 | 0/3 |
| 027 | 1 | 265 | 0/1 | 0/1 | 0/1 | 0/1 |
| 029 | 1 | 301 | 1/1 | 0/1 | 0/1 | 0/1 |
| 030 | 9 | 1282 | 7/9 | 2/9 | 0/9 | 3/9 |

## By fabric, improved method

| Fabric | Precision | Recall | F1 | Defective hit | Normal alarm |
|---|---:|---:|---:|---:|---:|
| 0 | 0.000 | 0.000 | 0.000 | 0/4 | 0/4 |
| 1 | 0.010 | 0.067 | 0.017 | 5/7 | 0/4 |
| 2 | 0.179 | 0.451 | 0.256 | 6/23 | 0/4 |
| 3 | 0.308 | 0.008 | 0.015 | 9/18 | 0/4 |
| 4 | 0.000 | 0.000 | 0.000 | 0/6 | 0/4 |
| 5 | 0.000 | 0.000 | 0.000 | 0/1 | 4/4 |
| 6 | 0.000 | 0.000 | 0.000 | 0/4 | 0/4 |

## Screening over three calibration splits (mean; selection rule: normal alarm <= 0.30, region recall >= 0.35, highest F1; 48 variants)

| Variant | F1 | F1 sd | F1 without code 010 | Recall | Region recall | Normal alarm |
|---|---:|---:|---:|---:|---:|---:|
| s2 q0.9999 open1min20 | 0.0817 | 0.0018 | 0.1205 | 0.086 | 0.377 | 0.18 |
| s124 q0.9999 open1min20 | 0.0616 | 0.0008 | 0.0725 | 0.123 | 0.478 | 0.61 |
| s2+v q0.9999 open1min20 | 0.0758 | 0.0017 | 0.1007 | 0.098 | 0.382 | 0.24 |
| s2+b q0.9999 open1min20 | 0.0740 | 0.0009 | 0.0261 | 0.282 | 0.382 | 0.23 |
| s1 q0.9999 open0min20 | 0.1066 | 0.0017 | 0.1919 | 0.085 | 0.197 | 0.15 |

## Follow-up: can cleanup recover tiny spots (code 019)? (three splits; no variant adopted)

```
open1 min20 strong Inf/1 : F1 0.0817 (sd 0.0018) region 0.377 hit 0.344 normalFA 0.179 spots019 0.17
open0 min20 strong 1.25/4 : F1 0.0863 (sd 0.0021) region 0.469 hit 0.455 normalFA 0.750 spots019 0.17
open0 min20 strong 1.5/4 : F1 0.0818 (sd 0.0018) region 0.395 hit 0.365 normalFA 0.512 spots019 0.17
open0 min20 strong 2/4 : F1 0.0808 (sd 0.0018) region 0.395 hit 0.365 normalFA 0.440 spots019 0.17
open0 min30 strong 1.5/4 : F1 0.0823 (sd 0.0023) region 0.338 hit 0.296 normalFA 0.405 spots019 0.17
open0 min50 strong 1.5/4 : F1 0.0837 (sd 0.0023) region 0.320 hit 0.275 normalFA 0.321 spots019 0.17
open0 min20 strong 1.5/8 : F1 0.0818 (sd 0.0018) region 0.395 hit 0.365 normalFA 0.500 spots019 0.17
open0 min50 strong 2/8 : F1 0.0786 (sd 0.0023) region 0.232 hit 0.175 normalFA 0.190 spots019 0.04
open0 min20 strong 2.5/4 : F1 0.0808 (sd 0.0018) region 0.395 hit 0.365 normalFA 0.440 spots019 0.17
```
Columns: opening radius, minimum area, strong-peak factor/smallest area. Code 019 hit share stayed at 0.17 or lower, so cleanup is not the limiting factor; the score does not exceed the threshold on most spots.
