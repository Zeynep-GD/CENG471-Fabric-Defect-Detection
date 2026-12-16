function P=t2Pool(F,s)
% s = [sigmaY sigmaX]. Pool SIGNED features along the support before any distance is taken.
P=F;if any(s>0),for k=1:size(F,3),P(:,:,k)=imgaussfilt(F(:,:,k),max(s,.3),'Padding','symmetric');end,end
m=median(reshape(P(1:4:end,1:4:end,:),[],size(F,3)));P=P-reshape(m,1,1,[]);
end
