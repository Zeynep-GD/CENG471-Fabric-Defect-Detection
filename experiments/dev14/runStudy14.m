function runStudy14
% Full reproduction with intermediate caches. For seed 42 alone use verify14.
setup14
testStep1Synthetic; testStep2Synthetic; testStep3Synthetic; testStep4Synthetic;
archive14;
replay14(42,false)
for seed=[42 7 19 71 101]
 replay14(seed)
end
cache14(true);cross14;
copyfile('results/metrics/dev14/cross.csv','results/metrics/dev14/crossBoth.csv');
cache14(false);cross14;
ribbon14;combine14(42)
for seed=[42 7 19 71 101]
 choice14(seed)
end
balance14;compare14;verify14;report14;panels14;
end
