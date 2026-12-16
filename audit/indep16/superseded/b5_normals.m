function b5_normals
% Where do "sound" frames look most anomalous to a plain DoG 3/12? Crops for visual check.
auditSetup;ids=["0001_000_04","0002_000_04","0003_000_04","0005_000_06","0007_000_06","0009_000_06","0006_000_05","0009_000_05","0007_000_03","0005_000_01"];P={};
for id=ids
 raw=imread("dataset/non_defective/"+id+".png");[J,x]=pwFlat(raw);D=imgaussfilt(J,3,'Padding','symmetric')-imgaussfilt(J,12,'Padding','symmetric');s=1.4826*median(abs(D(1:7:end)-median(D(:))));
 [v,i]=max(abs(D(:))/s);[r,c]=ind2sub(size(D),i);fprintf('%s peak %.1f sd sign %d at x=%d y=%d fabric starts %d\n',id,v,sign(D(i)),x(c),r,x(1));
 cx=min(max(x(c),129),size(raw,2)-128);a=raw(:,cx-128:cx+127);a=im2uint8(imadjust(im2double(a),stretchlim(a,[.002 .998])));b=repmat(a,1,1,3);
 rr=max(2,r-14):min(255,r+14);cc=max(2,x(c)-cx+129-14):min(255,x(c)-cx+129+14);b(rr([1 end]),cc,1)=255;b(rr([1 end]),cc,2:3)=0;b(rr,cc([1 end]),1)=255;b(rr,cc([1 end]),2:3)=0;
 P{end+1}=[b;zeros(6,256,3,'uint8')];
end
imwrite([cat(2,P{1:5});cat(2,P{6:10})],'audit/indep16/normal_outliers.png')
end
