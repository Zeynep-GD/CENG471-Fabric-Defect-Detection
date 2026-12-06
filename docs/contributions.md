# Individual contributions

Each team member records work they actually completed or reviewed. Link the relevant file, commit, pull request, test, experiment run, or report section. For joint work, record each person's role.

| Date | Team member | Completed work and individual role | Evidence |
| --- | --- | --- | --- |
| 2026-12-06 | Zeynep Gerçekdoğan | Took responsibility for P02, supplied the local dataset layout, and specified the validation and split requirements. Codex assisted with implementing the MATLAB validator, executing the initial audit, and drafting the documentation. | [MATLAB validator](../experiments/prepareDataset.m), [dataset audit](../dataset/README.md#local-audit) |
| 2026-12-06 | Zeynep Gerçekdoğan | Specified the P02-R rules for preserving originals, investigating grayscale and alpha, and handling the known exceptional files. The nine previews were reviewed with AI assistance. Zeynep ran the approved mode and produced the local manifest and canonical masks. Codex assisted with the validator revision, audits, previews, synthetic tests, and P02-FINAL rerun and documentation. | [Verified dataset](../dataset/README.md#final-manifest), [Synthetic check](../tests/testDatasetPreparation.m) |
| 2026-12-06 | Zeynep Gerçekdoğan | Took on P03 and specified the preprocessing, baseline, and mask cleanup requirements. Codex assisted with implementation, synthetic tests, development-only AFID checks, figure inspection, and technical documentation. | [P03 workflow](../README.md#p03-baseline-workflow), [Synthetic checks](../tests/testDetection.m) |
| | Duhan Demir | | |

Duhan's independent preview review and reproduction on his checkout are pending.
