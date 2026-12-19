function runTests(interactive)
%RUNTESTS Run the test suite on a temporary copy of the code with synthetic images.
% runTests(true) also drives every GUI control and needs a MATLAB desktop session.
% No AFID image is read and the repository is not modified.

if nargin == 0, interactive = false; end
root = fileparts(fileparts(mfilename('fullpath')));
originalFolder = pwd;
originalPath = path;
originalRng = rng;
fixture = tempname;
mkdir(fixture);
cleanup = onCleanup(@() restore(fixture,originalFolder,originalPath,originalRng));
copyfile(fullfile(root,'main.m'),fixture);
for folder = ["app","config","experiments","src","tests"]
    copyfile(fullfile(root,folder),fullfile(fixture,folder));
end
cd(fixture);
addpath(fullfile(fixture,'tests'));
for name = ["testDatasetPreparation","testDetection","testMetrics","testGabor","testGLCM", ...
        "testRunDetection","testSelectedContracts","testEvaluateFinal"]
    runOne(name,fixture);
end
makeDataset();
runOne("testGui",fixture);
if interactive, runOne("testGuiInteraction",fixture); end
disp('All tests passed.');
end

function runOne(name,fixture)
assert(startsWith(which(char(name)),fixture),'%s resolved outside the test copy.',name);
feval(char(name));
disp("PASS "+name);
end

function makeDataset()
%MAKEDATASET Write seven synthetic fabrics with 13 development and 1 test image each.

rng(42);
folders = ["dataset/defective","dataset/non_defective","dataset/ground_truth_binary"];
for folder = folders, mkdir(folder); end
lines = "image_id,image_path,mask_path,fabric_type,is_defective,split";
for fabric = 0:6
    for j = 1:14
        defective = j == 13;
        split = "dev";
        if j == 14, split = "test"; end
        id = string(sprintf('%04d_%03d_%02d',j,2*defective,fabric));
        folder = folders(2);
        mask = "";
        if defective
            folder = folders(1);
            mask = folders(3) + "/" + id + "_mask.png";
            gt = false(64,4096);
            gt(20:40,900:920) = true;
            imwrite(gt,mask);
        end
        file = folder + "/" + id + ".png";
        imwrite(uint8(randi([60 190],64,4096)),file);
        lines(end+1) = join([id,file,mask,compose("%02d",fabric),string(double(defective)),split],","); %#ok<AGROW>
    end
end
writelines(lines,'dataset/manifest.csv');
end

function restore(fixture,originalFolder,originalPath,originalRng)
cd(originalFolder);
path(originalPath);
rng(originalRng);
rmdir(fixture,'s');
end
