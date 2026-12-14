function [core,joined,wide]=local14(z,h,v,roi)
% Preserve weak long structures, reject isolated weak peaks. Avoid
% expanding an existing RMS blob with the wider Pilot A support.
z(~roi)=0;h=h&roi;v(~roi)=0;
core=imreconstruct(h & (z>=1.5 | v>=1),h);
core=core | bwareaopen(h,60);
if any(core(:))
 localMax=imdilate(z,true(17));
 core=bwareaopen(core & z>=.4*localMax,6);
end
wide=imreconstruct(v>1,v>.75);
if any(wide(:))
 wide=bwareaopen(wide & v>=.5*imdilate(v,true(21)),12);
end
% Only add distinct targets on the second scale.
joined=core | (wide & ~imreconstruct(wide & core,wide));
end
