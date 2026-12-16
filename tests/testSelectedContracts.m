function testSelectedContracts
% Isolated reference/cache tests and geometric edge cases.
root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'config'),fullfile(root,'src'),fullfile(root,'experiments'));
cfg = defaultConfig();
assert(isequal([cfg.selected.baseline cfg.selected.gabor cfg.selected.glcm cfg.selected.improved], ...
    ["baseline_cal20","gabor_cal6","glcm_smallWindow","improved_marginAB"]))
tmp = tempname;
mkdir(tmp);
cleanup = onCleanup(@() rmdir(tmp,'s'));
ids = compose("n%02d",(1:8)');
rows = table(ids,ids+".png",repmat("00",8,1),zeros(8,1),repmat("dev",8,1), ...
    'VariableNames',{'image_id','image_path','fabric_type','is_defective','split'});
[x,y] = meshgrid(1:256,1:64);
for k = 1:8
    raw = uint8(125+30*cos(x/3+k)+15*sin(y/4));
    imwrite(raw,fullfile(tmp,rows.image_path(k)));
end
first = selectedReferences("baseline",rows,tmp,true);
again = selectedReferences("baseline",rows,tmp,false);
assert(isequaln(first,again))
cache = fullfile(tmp,'results','calibration','baseline_r07b.mat');
saved = load(cache);
saved.refs.version = "stale";
saved.refs.threshold = 42;
save(cache,'-struct','saved')
assert(isequaln(first,selectedReferences("baseline",rows,tmp,true)))
cfg.general.fabricType = "00";
reject(@() runDetection(raw,"baseline",cfg,[]),'runDetection:InvalidReference')
reject(@() runDetection(raw,"baseline",cfg,saved.refs),'runDetection:InvalidReference')
wrong = first;
wrong.fabricType = "01";
reject(@() runDetection(raw,"baseline",cfg,wrong),'runDetection:WrongFabric')
for scan = {repmat(raw,1,1,3),im2double(raw),im2single(raw),uint16(raw)}
    reject(@() runDetection(scan{1},"improved",cfg,[]),'runDetection:InvalidScan')
end
cfg.glcm.windowSizePx = 12;
cfg.glcm.stridePx = 4;
reject(@() extractGLCMFeatures(zeros(12,11),cfg),'extractGLCMFeatures:ImageTooSmall')
assert(isequal(size(extractGLCMFeatures(zeros(12),cfg)),[1 1 4]))
assert(~any(selectedMask(ones(12),1,"gabor",cfg),'all'))

raw = uint8(150*ones(64,128));
empty = false(size(raw));
spot = empty;
spot(29:32,61:64) = true;
raw(spot) = 10;
p = struct('roi',~empty,'local',empty,'ribbon',empty,'localSupport',empty, ...
    'hybridScore',single(2*spot));
recovered = refineMarginAB(raw,p);
assert(any(recovered & spot,'all') && bwconncomp(recovered,8).NumObjects==1)
p.ribbon(10,1:100) = true;
assert(isequal(refineMarginAB(raw,p),p.ribbon))
p.ribbon = empty;
p.local(8,30) = true;
assert(isequal(refineMarginAB(raw,p),p.local))
p.local = empty;
p.roi(:,1:50) = false;
assert(~any(refineMarginAB(raw,p),'all'))
p.roi = ~empty;
p.hybridScore = single(1.2*spot);
assert(~any(refineMarginAB(raw,p),'all'))
p.hybridScore(27:36,60:69) = 2;
assert(~any(refineMarginAB(raw,p),'all'))
p.hybridScore = single(2*circshift(spot,[-27 0]));
assert(~any(refineMarginAB(circshift(raw,[-27 0]),p),'all'))
p.local(30,62) = true;
assert(isequal(refineMarginAB(raw,p),p.local))
disp('PASS testSelectedContracts')
end

function reject(call,id)
try
    call();
catch exception
    assert(strcmp(exception.identifier,id),exception.message)
    return
end
error('Expected rejection: %s',id)
end
