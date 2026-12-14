function setup14
assert(isfile('dataset/manifest.csv'),'Run from the repository root.')
if ~isfolder('results/metrics/dev14'),mkdir('results/metrics/dev14');end
addpath config src experiments experiments/step1_roi_ablation experiments/step2_postprocessing experiments/step3_detector_improvement experiments/step4_final_refinement
end
