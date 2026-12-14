function checkHandover(interactive)
% Run from a fresh MATLAB session. No real dataset files are used by tests.
if nargin==0, interactive=false; end
root=fileparts(fileparts(mfilename('fullpath')));
old=pwd; oldPath=path; state=rng;
tmp=tempname; mkdir(tmp);
guard=onCleanup(@()restore(tmp,old,oldPath,state));
copyfile(fullfile(root,'main.m'),tmp)
for folder=["app","src","config","tests","experiments","experiments/dev14", ...
 "experiments/step1_roi_ablation","experiments/step2_postprocessing", ...
 "experiments/step3_detector_improvement","experiments/step4_final_refinement"]
 mkdir(fullfile(tmp,folder))
 copyfile(fullfile(root,folder,'*.m'),fullfile(tmp,folder))
end
cd(tmp); addpath(fullfile(tmp,'tests'));
for name=["testDatasetPreparation","testDetection","testMetrics","testFabricROI", ...
 "testGabor","testGLCM","testImproved","testRunDetection","testEvaluateDev","testEvaluateFinal"]
 assert(startsWith(which(char(name)),tmp))
 feval(char(name)); disp("PASS "+name)
end
% The GUI tests intentionally copy a blocked image. Supply only synthetic PNGs.
rng(42); mkdir dataset; mkdir dataset/defective; mkdir dataset/non_defective; mkdir dataset/ground_truth_binary
rows="image_id,image_path,mask_path,fabric_type,is_defective,split";
for f=0:6
 for j=1:14
  defect=j==13; split="dev"; if j==14,split="test";end
  id=string(sprintf('%04d_%03d_%02d',j,2*defect,f));
  folder="non_defective"; mask="";
  if defect
   folder="defective";mask="dataset/ground_truth_binary/"+id+"_mask.png";
   g=false(64,4096);g(20:40,900:920)=true;imwrite(g,mask)
  end
  file="dataset/"+folder+"/"+id+".png";
  imwrite(uint8(randi([60 190],64,4096)),file)
  rows(end+1)=id+","+file+","+mask+","+compose("%02d",f)+","+double(defect)+","+split;
 end
end
writelines(rows,'dataset/manifest.csv')
addpath(fullfile(tmp,'app'))
assert(startsWith(which('guiResolveImage'),tmp))
testGui; disp("PASS testGui")
if interactive, testGuiInteraction; disp("PASS testGuiInteraction"); end
cd(root);addpath(fullfile(root,'audit'))
verifyEvidence
end
function restore(tmp,old,oldPath,state)
cd(old);path(oldPath);rng(state)
rmdir(tmp,'s')
end
