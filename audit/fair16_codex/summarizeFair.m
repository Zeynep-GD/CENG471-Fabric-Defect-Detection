function summarizeFair
files=["baseline_old","baseline_cases","gabor_old","gabor_cases","glcm_old","glcm_cases","improved_cases"];
if isfile('gabor_local_cases.csv'),files(end+1)="gabor_local_cases";end
for j=1:numel(files)
 item=readtable(files(j)+".csv",'TextType','string');
 assert(all(groupsummary(item,"method").GroupCount==91))
 if j==1,T=item;else,T=[T;item];end
end
S=metricSummary(T);
writetable(S,'all_scores.csv')
writetable(sortrows(T,{'method','id'}),'all_cases.csv')
end
