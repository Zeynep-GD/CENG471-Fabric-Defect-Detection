root=fileparts(fileparts(pwd));
addpath(fullfile(root,'config'),fullfile(root,'src'),genpath(fullfile(root,'experiments')));
cfg=defaultConfig;
opts=detectImportOptions(fullfile(root,'dataset','manifest.csv'),'Delimiter',',');
opts=setvartype(opts,{'image_id','image_path','mask_path','fabric_type','split'},'string');
D=readtable(fullfile(root,'dataset','manifest.csv'),opts);
D=D(D.split=="dev",:);
[C,E]=splitGaborDevelopment(D,42);
assert(height(C)==56 && height(E)==91 && isempty(intersect(C.image_id,E.image_id)));
for pair={ {C,'cal'},{E,'eval'} }
 t=pair{1}; old=readtable(fullfile(root,'audit',[t{2} '.csv']),'Delimiter',',','ReadVariableNames',true,'ExpectedNumVariables',6,'TextType','string');
 assert(isequal(sort(t{1}.image_id),sort(old.image_id)))
end
assert(all(endsWith(D.image_path,D.image_id+".png")) && all(endsWith(D.image_id,D.fabric_type)));

