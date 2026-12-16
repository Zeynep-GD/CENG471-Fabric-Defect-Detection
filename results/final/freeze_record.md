# CENG471 ID17 — R08 freeze record

Written before held-out access: 2026-12-16 16:01:41 +0300

- Frozen commit: cfb523072ba88dbf793494bcd24bb422ae65566e (origin/main)
- Selected: baseline_cal20, gabor_cal6, glcm_smallWindow, improved_marginAB (revision R07-B.1)
- Full parameters, calibration IDs and thresholds: protocol.txt and references_thresholds.csv in the test output folder.
- Dataset: 147 development, 97 held-out (41 defective, 56 normal), seed 42.
- Approval: stated in chat by Duhan on 2026-12-16 as a joint approval ("onaylıyoruz") of Zeynep and Duhan,
  for configuration freeze and the single official evaluation. No separate written approval by Zeynep
  is present in the repository; docs/FINAL_PROTOCOL.md was still marked "awaiting" at the frozen commit.
- Pre-run validation on development data only: 16 test functions passed, 364/364 masks and ROIs
  identical to archived kernels, 28/28 GUI cases identical, 0 development errors.
- No prior results/final folder or reservation existed.

## Launch attempt 1 — 2026-12-16 16:02 +0300: did not start

The shell stripped the double quotes around "test", so MATLAB failed while evaluating the argument
("Unrecognized function or variable 'test'") and never entered evaluateFinal. No reservation folder,
no output folder, no calibration run, no held-out image or annotation read, 0 of 388 evaluations.
Log: official_run_console.log. No relaunch without explicit team decision.

## Launch attempt 2 — 2026-12-16 16:43 +0300: relaunch approved by Duhan in chat ("Evet, başlat"). Command: official_run_command.m, log: official_run_console_2.log

## Result

Attempt 2 completed: test_20261216_164347, 388/388 image-method pairs, 0 errors, commit cfb5230. Post-hoc breakdowns (posthoc_by_code.csv, posthoc_by_size.csv) were computed from per_image.csv without running any detector; size bins (<1000, 1000-4999, >=5000 px) were chosen for that report. No rerun.

## Archive

Local full backup (includes examples and improved_references.mat): C:\School_Project\CENG471_R08_backup_20261216.
Not uploaded: example overlays (dataset pixels) and improved_references.mat (calibration cache).
improved_references.mat SHA-256: 2187583a46f1db4087839aeb44fe9cfb257e012b081ba53a42078bcc1c21d98d
posthoc_script.m computed the posthoc CSVs and ROI counts from saved results; it runs no detector.
The tracked test_20261216_164347/ folder keeps the single-run guard active in every clone.
