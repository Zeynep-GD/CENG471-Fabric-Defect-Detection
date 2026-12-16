function a7_cv
% Frozen detector under 3-fold normal cross-validation, plus counterfactual changes that only
% touch calibration numbers or switch one branch off. detect14 itself is called unchanged.
[~,~,d,C]=auditSetup(42);k=folds3(d);N=find(~d.is_defective);D=find(d.is_defective);
% per-normal wide maxima: whole guard vs interior
W=nan(height(d),4);
for i=N'
 [~,~,gd,w]=features14(imread(d.image_path(i)));W(i,1)=max(w(:));x=find(gd(1,:));
 in=false(size(gd));in(:,x(1)+32:x(end)-8)=true;W(i,2)=max(w(in));in([1:12 end-11:end],:)=false;W(i,3)=max(w(in));
 [~,p]=max(w(:));[y,xx]=ind2sub(size(w),p);W(i,4)=(xx-x(1)<32)+2*(y<=12|y>244);
end
writetable([d(:,{'image_id','fabric_type'}) array2table(W,'VariableNames',{'full','inX','inXY','where'})],'audit/indep16/a7_widemax.csv');
T=table;
for f=1:3
 c=d(N(k(N)~=f),:);file=fullfile(C,"cv"+f+".mat");
 if isfile(file),load(file,'refs');else,refs=fit14(c);save(file,'refs');end
 for i=[N(k(N)==f);D]'
  r=d(i,:);raw=imread(r.image_path);g=readGT(r,size(raw));R=refs.("f_"+r.fabric_type);
  q=N(k(N)~=f&d.fabric_type(N)==r.fabric_type);
  [m0,p0]=detect14(raw,R);
  R1=R;R1.widePeak=max(W(q,2));[m1,p1]=detect14(raw,R1);          % left 32 px not allowed to set the threshold
  R2=R;R2.widePeak=1.15*median(W(q,2));[m2,p2]=detect14(raw,R2);  % robust centre instead of the maximum
  V={"frozen",m0;"noStrict",p0.localSupport|p0.ribbon;"noRibbon",p0.local;"calibInterior",m1;"calibInterior_noStrict",p1.localSupport|p1.ribbon; ...
     "calibMedian",m2;"calibMedian_noStrict",p2.localSupport|p2.ribbon;"wideOnly_calibMedian",p2.simple};
  for a=1:size(V,1),t=mrow(r.image_id,r.fabric_type,r.is_defective,V{a,1},V{a,2},g);t.fold=f;T=[T;t];end
 end
end
writetable(T,'audit/indep16/a7_cv.csv')
S=summ(T);disp(S.m');show(S);writetable(S,'audit/indep16/a7_summary.csv')
for f=1:3,s=summ(T(T.fold==f,:));disp(s(:,{'m','imgTP','imgFP','touch','iou10','iou50','miF1','maIoU','a25'}));end
end
