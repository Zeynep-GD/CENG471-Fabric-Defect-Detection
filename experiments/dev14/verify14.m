function verify14
[c,e]=loadDevSplitStep1(pwd);
refs=fit14(c);
out="results/metrics/dev14/";
save(out+"refs.mat","refs")
T=table;
for j=1:height(e)
 id=e.image_id(j);raw=imread(e.image_path(j));
 timer=tic;
 [mask,p]=detect14(raw,refs.("f_"+e.fabric_type(j)));
 elapsed=toc(timer);
 assert(islogical(mask)&&isequal(size(mask),size(raw))&&~any(mask(~p.roi)))
 if isfile(out+id+"_choice.mat") && isfile(out+id+"_balanced.mat")
  a=load(out+id+"_choice.mat","cand");b=load(out+id+"_balanced.mat","b");
  assert(isequal(mask,a.cand{2}) && isequal(p.balanced,b.b))
 end
 g=false(size(mask));if e.is_defective(j),g=imread(e.mask_path(j))>0;end
 for method=["dualStrict","balanced","localOnly","ribbonOnly","RMS"]
  switch method
   case "dualStrict",m=mask;
   case "balanced",m=p.balanced;
   case "localOnly",m=p.local;
   case "ribbonOnly",m=p.ribbon;
   case "RMS",m=p.step4;
  end
  T=[T;table(id,method,nnz(g),nnz(m&g),nnz(m&~g),elapsed,'VariableNames',{'id','method','gt','tp','fp','seconds'})];
 end
end
writetable(T,out+"direct.csv")
disp("Verified "+height(e)+" full scans, median seconds "+median(T.seconds))
end
