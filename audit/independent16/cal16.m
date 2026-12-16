init16
disp(version);disp(ver('images'))
for seed=[42 7 19 71 101]
 [A,B]=splitGaborDevelopment(D,seed);
 refs=calibrateFinalImproved(A,root);
 save("refs"+seed+".mat",'refs','A','B');
end
