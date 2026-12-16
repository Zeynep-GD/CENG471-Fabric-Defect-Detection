function D=t2Dist(P,iC)
% Hotelling / Mahalanobis distance for every pixel.
[h,w,k]=size(P);Q=reshape(P,[],k);D=reshape(sqrt(max(sum((Q*single(iC)).*Q,2),0)),h,w);
end
