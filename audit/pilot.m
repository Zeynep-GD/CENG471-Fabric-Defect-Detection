function pilot
addpath src config experiments
d=readtable('dataset/manifest.csv','TextType','string'); d=d(d.split=="dev",:);
[c,e]=splitGaborDevelopment(d,42); d=[c;e]; T=table; P=zeros(height(c),3);
for j=1:height(d)
 r=d(j,:); id=r.image_id; I=im2single(imread(r.image_path)); w=size(I,2);
 assert(size(I,1)==256 && endsWith(r.image_path,id+".png"))
 % Reject sustained abnormal strip statistics in left 35 percent.
 F=[mean(I);std(I,0,1);mean(abs(diff(I)))];
 F=movmean(F,12,2); center=median(F(:,round(.4*w):end),2);
 flags=any(abs(F-center)>[.055;.32*center(2);.32*center(3)],1);
 last=find(movsum(flags,20)>13 & (1:w)<.35*w,1,'last');
 if isempty(last),last=0;end
 cut=last+32; J=I(:,cut+1:end);
 a=imgaussfilt(J,1,'Padding','symmetric'); b=imgaussfilt(J,3,'Padding','symmetric');
 h=imgaussfilt(J,12,'Padding','symmetric');
 maps=cat(3,abs(a-b),abs(b-h),imboxfilt(abs(J-a),[9 9],'Padding','symmetric'));
 S=zeros(size(maps),'single');
 for k=1:3
 v=maps(:,:,k); z=v(1:4:end,1:4:end); mu=median(z(:)); sd=max(.001,1.4826*median(abs(z(:)-mu)));
 s=abs(v-mu)/sd;
 S(:,:,k)=imboxfilt(s,[5 5],'Padding','symmetric');
 end
 if j<=height(c),P(j,:)=max(S,[],[1 2]);continue;end
 thr=max(P(c.fabric_type==r.fabric_type,:),[],1);
 Z=S./reshape(thr,1,1,3); g=false(size(I));
 if r.is_defective,g=imread(r.mask_path)>0;end
 for k=[2 3 4]
 if k==4,s=max(Z,[],3);else,s=Z(:,:,k);end
 for t=[.8 1 1.2]
 p=false(size(I)); p(:,cut+1:end)=imreconstruct(s>t,s>.65*t);
 p=bwareaopen(p,12); tp=nnz(p&g); fp=nnz(p&~g); gt=nnz(g); lost=nnz(g(:,1:cut)); leftfp=nnz(p(:,1:512)&~g(:,1:512));
 cc=bwconncomp(g); hits=sum(cellfun(@(x)any(p(x)),cc.PixelIdxList));
 T=[T;table(id,k,t,cut,lost,gt,tp,fp,leftfp,hits)];
 if k==2 && t==1 && ismember(id,["0002_002_00","0005_002_01","0016_006_02","0102_010_03","0013_000_05","0002_000_02"])
 save("audit/p_"+id+".mat","p")
 end
 end
 end
end
writetable(T,'audit/pilot.csv'); writematrix(P,'audit/maxima.csv')
end
