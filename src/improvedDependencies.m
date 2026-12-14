function restore = improvedDependencies()
% Expose the validated MATLAB kernels shared with the archived dev14 runs.
root = fileparts(fileparts(mfilename('fullpath')));
folders = ["dev14","step1_roi_ablation","step2_postprocessing", ...
    "step3_detector_improvement","step4_final_refinement"];
previous = path;
restore = onCleanup(@() pathBeforeRestore());
directories = cellstr(fullfile(root,'experiments',folders));
addpath(directories{:});

    function pathBeforeRestore()
        path(previous);
    end
end
