function inspect14
[~,e]=loadDevSplitStep1(pwd);out="results/metrics/dev14/";
B=[];C=[];T=table;
for j=1:height(e)
 r=e(j,:);id=r.image_id;I=im2single(imread(r.image_path));J=preprocessImage(imread(r.image_path),defaultConfig);
 [roi,q]=detectEdgeConnectedROIv2Step4(J,[],true);x=find(roi(1,:),1);g=false(size(I));
 if r.is_defective,g=imread(r.mask_path)>0;end
 if contains(id,"_010_")
 [y,u]=find(g);[~,i]=min(abs(u-median(u)));c=u(i);y=y(i);
 yy=max(1,min(129,y-64))+(0:127);xx=max(1,min(size(I,2)-239,c-120))+(0:239);
 v=I(yy,xx);v2=imadjust(v);B=[B;v2 single(g(yy,xx))];
 fprintf('%s x %d-%d y %d-%d\n',id,min(u),max(u),min(find(any(g,2))),max(find(any(g,2))))
 end
 if endsWith(id,"_01")||endsWith(id,"_05"),C=[C;I(80:112,1:620)];end
 F=movmean([mean(abs(diff(I,1,1)));mean(abs(diff(I,1,2)),1) 0;std(I);mean(I)],17,2);
 ref=median(F(:,1600:end),2);b=F(:,1:600)./ref;
 cut=find(movsum(all(b(1:2,:)>.7 & b(1:2,:)<1.4),[0 31])>=28,1);
 if isempty(cut),cut=0;end
 T=[T;table(id,x,cut,mean(b(1,1:32)),mean(b(2,1:32)),max(b(1,:)),min(b(1,:)),nnz(g(:,1:600)),'VariableNames',split("id x cut v h peak low gt")')];
end
imwrite(B,out+"patch.png");imwrite(C,out+"bounds.png");writetable(T,out+"edges.csv")
end
