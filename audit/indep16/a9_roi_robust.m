function a9_roi_robust
% Production ROI (features14 path) on 147 dev frames under mild, physically plausible input changes.
[~,~,d]=auditSetup(42);names=["as is","gain 0.9","gain 1.1 (clipped)","offset +0.04","noise sd 0.01","blur sd 0.6","no pre-smoothing","mirrored"];
B=nan(height(d),numel(names));L=B;rng(1)
for j=1:height(d)
 I=im2double(imread(d.image_path(j)));g=readGT(d(j,:),size(I));
 for a=1:numel(names)
  K=I;q=g;sm=true;switch a,case 2,K=.9*I;case 3,K=min(1,1.1*I);case 4,K=min(1,I+.04);case 5,K=min(1,max(0,I+.01*randn(size(I))));case 6,K=imgaussfilt(I,.6);case 7,sm=false;case 8,K=fliplr(I);q=fliplr(g);end
  P=K;if sm,P=preprocessImage(K,defaultConfig());end
  gd=edge14(im2single(K),detectEdgeConnectedROIv2Step4(P,defaultStep1ROIConfig(),true));if a==8,gd=fliplr(gd);end
  B(j,a)=find(gd(1,:),1);L(j,a)=nnz(g&~gd);
 end
end
T=[d(:,{'image_id','fabric_type'}) array2table(B)];writetable(T,'audit/indep16/a9_roi.csv')
for a=1:numel(names),df=abs(B(:,a)-B(:,1));fprintf('%-20s start moves >24px: %3d/147  >200px: %3d  no cut at all: %3d  lost GT px %d\n',names(a),nnz(df>24),nnz(df>200),nnz(B(:,a)==1),sum(L(:,a)));end
m=B(:,1)==1;disp(d.image_id(m)')
u=abs(B(:,2)-B(:,1))>24|abs(B(:,5)-B(:,1))>24|abs(B(:,6)-B(:,1))>24;disp(groupcounts(d(u,:),'fabric_type'))
end
