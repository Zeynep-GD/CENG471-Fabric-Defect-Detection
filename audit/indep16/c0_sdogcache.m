function c0_sdogcache
% Signed DoG maps for every dev frame (no reference needed: scaled by the image's own median/MAD).
[~,~,d,C]=auditSetup(42);sc=[2 8;3 12;4 16];
for i=1:height(d)
 raw=imread(d.image_path(i));[J,x]=pwFlat(raw);M=zeros([size(J) 3],'single');
 for q=1:3,D=imgaussfilt(J,sc(q,1),'Padding','symmetric')-imgaussfilt(J,sc(q,2),'Padding','symmetric');u=D(1:4:end,1:4:end);M(:,:,q)=(D-median(u(:)))/(1.4826*median(abs(u(:)-median(u(:)))));end
 g=readGT(d(i,:),size(raw));
 save(fullfile(C,d.image_id(i)+"_sdog.mat"),'M','x','g');
end
end
