function archiveSelectedMasks(methods)
if nargin==0, methods = ["improved","baseline","gabor","glcm"]; end
% Run only the selected archived kernels. Expose their file-local functions
% in a temporary directory without changing the archived runners.
root = fileparts(fileparts(mfilename('fullpath')));
old = path;
tmp = tempname;
mkdir(tmp);
cleanup = onCleanup(@() restore(tmp,old));
source = fullfile(root,'audit','fair16_codex');
addpath(tmp,source,fullfile(root,'app'),fullfile(root,'src'),fullfile(root,'config'), ...
    fullfile(root,'experiments'),fullfile(root,'audit','independent16'));
addpath(genpath(fullfile(root,'experiments')));
extract = @(file) string(fileread(fullfile(source,file)));
code = extract('fairRun.m');
writelines("function [legacy,robust]=fitModels"+extractAfter(code,"function [legacy,robust]=fitModels"),fullfile(tmp,'fitModels.m'));
writelines("function score=nativeScore"+extractAfter(code,"function score=nativeScore"),fullfile(tmp,'nativeScore.m'));
writelines("function mask=refineImproved"+extractAfter(extract('improvedFair.m'),"function mask=refineImproved"),fullfile(tmp,'refineImproved.m'));
% Exclude the unused adaptive Gabor bank and the unused 32px GLCM pass.
code = extract('featureFair.m');
code = extractBefore(code,"    cfg.gabor.wavelengthsPx=") + ...
    "    F={fixed};time=tFixed;" + newline + " case ""glcm""" + newline + ...
    "    cfg.glcm.windowSizePx=12;" + extractAfter(code,"cfg.glcm.windowSizePx=12;");
code = replace(code,"F{2}=pack","F{1}=pack");
code = replace(code,"time=[tFixed toc(timer)]","time=toc(timer)");
writelines(replace(code,"featureFair(","archiveFeatures("),fullfile(tmp,'archiveFeatures.m'));
rehash
catalog = guiImageCatalog();
C = catalog(catalog.isReference,:);
E = catalog(~catalog.isReference,:);
for name = ["cal","eval"]
    data = readtable(fullfile(root,'audit',name+".csv"),'Delimiter',',', ...
        'ExpectedNumVariables',6,'ReadVariableNames',true,'TextType','string');
    if name=="cal", rows=C; else, rows=E; end
    assert(isequal(sort(rows.image_id),sort(data.image_id)))
end
out = fullfile(root,'results','metrics','r07_archive');
if ~isfolder(out), mkdir(out); end
cfg = defaultConfig();
if any(methods=="improved"), refs = calibrateFinalImproved(C,root); end
for method = methods
    if method~="improved"
        mode = extractAfter(cfg.selected.(method),"_");
        opts = detectImportOptions(fullfile(source,method+"_thresholds.csv"),'Delimiter',',');
        opts = setvartype(opts,{'fabric','mode'},'string');
        thresholds = readtable(fullfile(source,method+"_thresholds.csv"),opts);
    end
    for fabric = unique(C.fabric_type)'
        if method~="improved"
            rows = C(C.fabric_type==fabric,:);
            memory = cell(8,1);
            for j = 1:8
                [I,~,roi] = features14(imread(fullfile(root,rows.image_path(j))));
                planes = archiveFeatures(I(:,roi(1,:)),cfg,method,[]);
                memory{j} = planes{1};
            end
            [legacy,robust] = fitModels(memory,method);
            threshold = single(thresholds.threshold(thresholds.fabric==fabric & thresholds.mode==mode));
        end
        rows = E(E.fabric_type==fabric,:);
        for j = 1:height(rows)
            raw = imread(fullfile(root,rows.image_path(j)));
            if method=="improved"
                ref = refs([refs.fabricType]==fabric).dualStrict;
                [~,parts] = detect14(raw,ref);
                roi = parts.roi;
                mask = refineImproved(raw,parts);
                threshold = ref.hybrid.threshold;
            else
                [I,~,roi] = features14(raw);
                col = roi(1,:);
                features = archiveFeatures(I(:,col),cfg,method,[]);
                score = nativeScore(features{1},method,mode,legacy,robust,1);
                if method=="baseline"
                    small = postprocessMask(score>threshold,cfg);
                else
                    small = bwareaopen(score>threshold,6,8);
                end
                mask = false(size(raw));
                mask(:,col) = small;
            end
            save(fullfile(out,method+"_"+rows.image_id(j)+".mat"),'mask','roi','threshold');
        end
        disp(method+" "+fabric)
    end
end
end

function restore(tmp,old)
path(old);
rmdir(tmp,'s');
end
