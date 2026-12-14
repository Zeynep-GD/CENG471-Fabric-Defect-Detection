function probe14
[c,e]=loadDevSplitStep1(pwd);t=[c;e]; B=[];
for j=1:height(t)
 id=t.image_id(j);
 if ~contains(id,"_010_")&&~endsWith(id,"_01")&&~endsWith(id,"_05")&&t.is_defective(j),continue;end
 I=im2single(imread(t.image_path(j)));g=false(size(I));if t.is_defective(j),g=imread(t.mask_path(j))>0;end
 F=movmean([mean(abs(diff(I)));mean(abs(diff(I,1,2)),1) 0],17,2); F=F./median(F(:,1600:end),2);
 if endsWith(id,"_01")||endsWith(id,"_05")
 ix=find(movsum(F(1,:)>.55 & F(2,:)>.62,[0 23])>=21,1);
 fprintf('%s begin %d gt %g grad %.2f %.2f\n',id,ix,min([inf find(any(g))]),mean(F(1,1:16)),mean(F(2,1:16)));
 end
 if ~contains(id,"_010_")&&~endsWith(id,"_03"),continue;end
 J=I(:,1260:end);G=g(:,1260:end);
 row=[];
 for k=1:10
 v=abs(J(1+k:end,:)-J(1:end-k,:));
 v=imboxfilt(v,[3 31]);gg=G(1+floor(k/2):end-ceil(k/2),:);
 row=[row median(v(:)) median(v(gg))];if k==6||k==7||k==8||k==9
 if k==6,u=[];end
 u=[u imresize(v(1:245,1:800),[128 310])];
 end
 end
 if t.is_defective(j)||isempty(B)
 B=[B;imadjust(u)];fprintf('%s ',id);fprintf('%.3f/%.3f ',row);fprintf('\n')
 end
end
imwrite(B,"results/metrics/dev14/lag.png")
end
