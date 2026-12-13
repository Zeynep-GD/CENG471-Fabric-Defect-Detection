function robustness
addpath src config experiments
d=readtable('dataset/manifest.csv','TextType','string'); d=d(d.split=="dev",:);
assert(numel(unique(d.image_id))==147)
P=zeros(147,1);C=zeros(147,1);hash=strings(147,1);
for j=1:147
 r=d(j,:); id=r.image_id; raw=imread(r.image_path);
 assert(isa(raw,'uint8')&&ismatrix(raw)&&size(raw,1)==256&&endsWith(r.image_path,id+".png"))
 hash(j)=string(mat2str(java.security.MessageDigest.getInstance('SHA-256').digest(typecast(raw(:),'int8'))));
 [S,C(j)]=scores(raw);P(j)=max(S(:));
end
assert(numel(unique(hash))==147)
T=table;
for seed=[42 7 19 71 101]
[c,e]=splitGaborDevelopment(d,seed); cal=ismember(d.image_id,c.image_id);
A=zeros(91,8);
for j=1:91
 r=e(j,:);[S,cut]=scores(imread(r.image_path));thr=max(P(cal&d.fabric_type==r.fabric_type));S=S/thr;
 p=false(256,size(S,2)+cut);p(:,cut+1:end)=imreconstruct(S>1,S>.65);p=bwareaopen(p,12);
 g=false(size(p));if r.is_defective,g=imread(r.mask_path)>0;end
 tp=nnz(p&g);fp=nnz(p&~g);gt=nnz(g); A(j,:)=[tp fp gt tp>0 gt==0&&fp>0 tp/(gt+fp)>=.1 tp/(gt+fp)>=.5 gt>0&&fp+tp>0];
end
v=sum(A);T=[T;array2table([seed v 2*v(1)/sum([2*v(1),v(2),v(3)-v(1)])],'VariableNames',split("seed tp fp gt hit alarm iou10 iou50 anyPrediction F1")')];
end
disp(T);writetable(T,'audit/robustness.csv');
end
function [S,cut]=scores(raw)
 I=im2single(raw);w=size(I,2);
 % Reject sustained abnormal strip statistics in left 35 percent.
 F=[mean(I);std(I,0,1);mean(abs(diff(I)))];
 F=movmean(F,12,2); center=median(F(:,round(.4*w):end),2);
 flags=any(abs(F-center)>[.055;.32*center(2);.32*center(3)],1);
 last=find(movsum(flags,20)>13 & (1:w)<.35*w,1,'last');
 if isempty(last),last=0;end
 cut=last+32; J=I(:,cut+1:end);
 a=imgaussfilt(J,1,'Padding','symmetric'); b=imgaussfilt(J,3,'Padding','symmetric');
 h=imgaussfilt(J,12,'Padding','symmetric');

 v=abs(b-h);z=v(1:4:end,1:4:end); mu=median(z(:)); sd=max(.001,1.4826*median(abs(z(:)-mu)));
 S=imboxfilt(abs(v-mu)/sd,[5 5],'Padding','symmetric');
end
