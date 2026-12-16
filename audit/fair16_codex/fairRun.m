function fairRun(method)
setupFair
mu=[];thresholds=[];
for f=unique(C.fabric_type)'
 rows=C(C.fabric_type==f,:);validation=E(E.fabric_type==f,:);
 index=find([improvedRefs.fabricType]==f);
 period=improvedRefs(index).dualStrict.model.dominantWavelengthPx(1);
 if method=="baseline",variants=[1 1 1 1 2 2];
 elseif method=="gabor",variants=[1 1 1 1 1 2 2 2];
 else,variants=[1 1 1 1 2 2 2 2];
 end
 configs=configurations(method);
 peaks=nan(height(rows),numel(configs));
 for j=1:height(rows)
  raw=imread(fullfile(root,rows.image_path(j)));
  [I,~,guard]=features14(raw);
  [memory(j,:),~]=featureFair(I(:,guard(1,:)),cfg,method,period);
 end
 [legacy,robust]=fitModels(memory,method);
 for v=1:numel(configs)
  mode=configs(v);if mode=="roiFixed",continue;end
  for j=1:height(rows)
   score=nativeScore(memory{j,variants(v)},method,mode,legacy,robust,variants(v));
   support=areaRule(mode);
   peaks(j,v)=componentPeak(score,support);
  end
 end
 threshold=max(peaks,[],1);
 if method=="baseline",threshold(1)=.08;else,threshold(1)=3;end
 if method=="baseline"
  threshold(4)=.9*threshold(3);
  threshold(end)=threshold(end-1);
 elseif method=="glcm"
  threshold(end)=.9*threshold(end-1);
 else
  threshold(end)=threshold(end-1);
 end
 thresholds=[thresholds;table(repmat(f,numel(configs),1),configs(:),threshold(:),...
  repmat(period,numel(configs),1),'VariableNames',{'fabric','mode','threshold','period'})];
 clear memory
 for j=1:height(validation)
  row=validation(j,:);raw=imread(fullfile(root,row.image_path));
  t0=tic;[I,~,roi]=features14(raw);col=roi(1,:);prepare=toc(t0);
  [features,featureTime]=featureFair(I(:,col),cfg,method,period);
  g=false(size(raw));if row.is_defective,g=imread(fullfile(root,row.mask_path))>0;end
  for v=1:numel(configs)
   t0=tic;mode=configs(v);
   score=nativeScore(features{variants(v)},method,mode,legacy,robust,variants(v));
   if areaRule(mode)==20
    small=postprocessMask(score>threshold(v),cfg);
   else
    small=bwareaopen(score>threshold(v),6,8);
   end
   b=false(size(raw));b(:,col)=small;
   if v==numel(configs) && method~="glcm",b=compactFair(raw,b,col);end
   record(j,v)=measureFair(row.image_id,method+"_"+mode,b,g,prepare+featureTime(variants(v))+toc(t0));
  end
 end
 if exist('rt','var'),rt=[rt;struct2table(record(:))];else,rt=struct2table(record(:));end
 fprintf('%s fabric %s done\n',method,f)
 clear record
end
writetable(rt,method+"_cases.csv")
writetable(thresholds,method+"_thresholds.csv")
writetable(metricSummary(rt),method+"_scores.csv")
end

function modes=configurations(method)
common=["roiFixed","cal20","cal6"];
switch method
 case "baseline",modes=[common "raw6" "contrast" "contrastBoundary"];
 case "gabor",modes=[common "robustRms" "robustMax" "periodRms" "periodMax" "periodBoundary"];
 case "glcm",modes=[common "robust32" "smallWindow" "smallRms" "smallCenter" "smallCenterLoose"];
end
end

function sizePx=areaRule(mode)
if ismember(mode,["roiFixed","cal20"]),sizePx=20;else,sizePx=6;end
end

function [legacy,robust]=fitModels(memory,method)
for k=1:size(memory,2)
 if method=="baseline",legacy=[];robust=[];return;end
 sample=[];
 for j=1:size(memory,1)
  value=memory{j,k};if isstruct(value),value=value.values;end
  M=reshape(value,[],size(value,3));
  if method=="gabor",M=M(1:16:end,:);end
  sample=[sample;M];
 end
 legacy(k).mean=mean(sample,1);legacy(k).std=max(std(sample,1,1),1e-6);
 center=median(sample,1);
 robust(k).mean=center;
 robust(k).std=max(1.4826*median(abs(sample-center),1),.15*legacy(k).std+1e-6);
end
end

function score=nativeScore(F,method,mode,legacy,robust,k)
if method=="baseline",score=F;return;end
model=robust(k);
if ismember(mode,["roiFixed","cal20","cal6"]),model=legacy(k);end
if method=="glcm",value=F.values;else,value=F;end
Z=abs(value-reshape(model.mean,1,1,[]))./reshape(model.std,1,1,[]);
if ismember(mode,["robustMax","periodMax","periodBoundary","smallWindow"])
 result=max(Z,[],3);
else
 result=sqrt(mean(Z.^2,3));
end
if method~="glcm",score=result;return;end
if startsWith(mode,"smallCenter")
 [X,Y]=meshgrid(1:F.size(2),1:F.size(1));
 G=griddedInterpolant({double(F.y+(F.window-1)/2),double(F.x+(F.window-1)/2)},double(result),"linear","nearest");
 score=single(G(Y,X));return
end
score=zeros(F.size,'single');
for x=1:numel(F.x)
 xx=F.x(x)+(0:F.window-1);
 for y=1:numel(F.y)
  yy=F.y(y)+(0:F.window-1);
  score(yy,xx)=max(score(yy,xx),result(y,x));
 end
end
end

function peak=componentPeak(score,minSize)
% Largest level supporting a surviving component, with the scoring mask's morphology.
lo=0;hi=max(score,[],'all');
for attempt=1:11
 trial=(lo+hi)/2;
 if minSize==20
  mask=postprocessMask(score>trial,defaultConfig);
 else
  mask=bwareaopen(score>trial,minSize,8);
 end
 if any(mask(:)),lo=trial;else,hi=trial;end
end
peak=hi;
end
