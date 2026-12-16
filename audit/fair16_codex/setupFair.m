addpath(fullfile(fileparts(pwd),'independent16'))
init16
assert(all(C.split=="dev") && all(E.split=="dev"))
load('../independent16/refs42.mat','refs')
improvedRefs=refs;

