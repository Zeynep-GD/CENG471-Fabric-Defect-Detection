function [J,x]=pwFlat(raw)
I=im2single(raw);gd=t2ROI(I);x=find(gd(1,:));J=I(:,x);
B=imgaussfilt(J,32,'Padding','symmetric');J=J-B;s=sqrt(imgaussfilt(J.^2,32,'Padding','symmetric'));J=J./max(s,.01);
end
