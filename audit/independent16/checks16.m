init16
load refs42.mat
row=E(1,:);raw=imread(fullfile(root,row.image_path));
ref=refs([refs.fabricType]==row.fabric_type);
R=runDetection(raw,'improved',cfg,ref);
try
 RGB=runDetection(repmat(raw,1,1,3),'improved',cfg,ref);
 disp("RGB mask diff "+nnz(xor(R.mask,RGB.mask))+" score diff "+max(abs(R.score-RGB.score),[],'all'))
catch er,disp(getReport(er,'basic'));end
% Deliberately colored RGB frame with unchanged first plane.
try
 J=cat(3,raw,255-raw,raw);
 A=runDetection(J,'improved',cfg,ref);
 disp("Colored RGB result "+nnz(A.mask))
catch er,disp(getReport(er,'basic'));end
I=preprocessImage(raw,cfg);
L=extractGLCMFeatures(I(1:32,1:32),cfg);
for col=[1 905 2100 3100]
 J=I(1:32,col:col+31);L=extractGLCMFeatures(J,cfg);
 G=graycomatrix(min(15,floor(J*16)),'Offset',cfg.glcm.offsetsPx,'NumLevels',16,'GrayLimits',[0 15],'Symmetric',true);
 P=graycoprops(G);a=P.Correlation;a(isnan(a))=1;
 delta=reshape(L,1,4)-[mean(P.Contrast) mean(a) mean(P.Energy) mean(P.Homogeneity)];
 disp("GLCM error "+max(abs(delta)))
end
