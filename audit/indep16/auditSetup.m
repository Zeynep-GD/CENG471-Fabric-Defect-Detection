function [c,e,d,C]=auditSetup(seed)
% Independent audit 2026-12-16. Only split==dev rows are ever returned.
if nargin<1,seed=42;end
root=fileparts(fileparts(fileparts(mfilename('fullpath'))));cd(root)
addpath config src experiments audit/indep16
for f=["dev14","step1_roi_ablation","step2_postprocessing","step3_detector_improvement","step4_final_refinement"]
 addpath(fullfile('experiments',f))
end
o=detectImportOptions('dataset/manifest.csv','Delimiter',',');
o=setvartype(o,{'image_id','image_path','mask_path','fabric_type','split'},'string');
d=readtable('dataset/manifest.csv',o);d=d(d.split=="dev",:);assert(height(d)==147)
[c,e]=splitGaborDevelopment(d,seed);
C=string(getenv('AUDIT_CACHE'));if C=="",C="audit/indep16/cache";end
if ~isfolder(C),mkdir(C);end
end
