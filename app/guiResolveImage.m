function info = guiResolveImage(filePath)
%GUIRESOLVEIMAGE Check image eligibility before the GUI can decode it.

root = fileparts(fileparts(mfilename('fullpath')));
info = struct('allowed',false,'reason',"",'imagePath',"",'imageId',"", ...
    'fabricType',"",'isDefective',false,'gtPath',"",'isReference',false,'isDataset',false);
file = java.io.File(char(filePath));
if ~file.isAbsolute()
    file = java.io.File(fullfile(pwd,char(filePath)));
    if ~file.isFile()
        file = java.io.File(fullfile(root,char(filePath)));
    end
end
requested = string(file.toPath().toAbsolutePath().normalize().toString());
info.imagePath = requested;
if ~file.isFile()
    info.reason = "The image file does not exist or cannot be opened.";
    return;
end
actual = realPath(file.toPath());
info.imagePath = actual;
file = java.io.File(char(actual));

manifestPath = fullfile(root,'dataset','manifest.csv');
opts = detectImportOptions(manifestPath,'Delimiter',',');
opts = setvartype(opts,{'image_path','split'},'string');
manifest = readtable(manifestPath,opts);
testPaths = fullfile(root,manifest.image_path(manifest.split == "test"));
testPaths = replace(testPaths,["/", "\"],filesep);
info.reason = "Held-out test images cannot be opened in this app.";
if any(samePath(actual,testPaths) | samePath(requested,testPaths))
    return;
end
catalog = guiImageCatalog();
devPaths = replace(fullfile(root,catalog.image_path),["/", "\"],filesep);
dataset = fullfile(root,'dataset');
actualDataset = realPath(java.io.File(dataset).toPath());
row = find(samePath(requested,devPaths),1);
if isempty(row) && startsWith(requested,string(dataset) + filesep,'IgnoreCase',ispc)
    info.reason = "Only development image paths can be opened from the dataset folder.";
    return;
end
if isempty(row) && startsWith(actual,actualDataset + filesep,'IgnoreCase',ispc)
    relativePath = extractAfter(actual,strlength(actualDataset));
    row = find(samePath(string(dataset) + relativePath,devPaths),1);
    if isempty(row)
        info.reason = "Only development image paths can be opened from the dataset folder.";
        return;
    end
end
canonicalDev = false;
if ~isempty(row)
    relativePath = extractAfter(devPaths(row),strlength(string(dataset)));
    canonicalDev = samePath(actual,actualDataset + relativePath);
end
if ~canonicalDev
    for testPath = reshape(testPaths,1,[])
        if sameBytes(file,java.io.File(char(testPath)))
            return;
        end
    end
end
if isempty(row)
    for k = 1:height(catalog)
        if sameBytes(file,java.io.File(char(devPaths(k))))
            row = k;
            break;
        end
    end
end

info.allowed = true;
info.reason = "";
if ~isempty(row)
    info.imageId = catalog.image_id(row);
    info.fabricType = catalog.fabric_type(row);
    info.isDefective = logical(catalog.is_defective(row));
    info.isReference = catalog.isReference(row);
    info.isDataset = true;
    maskPath = catalog.mask_path(row);
    if ~ismissing(maskPath) && strlength(maskPath) > 0
        info.gtPath = fullfile(root,maskPath);
    end
end
end

function result = samePath(a,b)
if ispc
    result = strcmpi(a,b);
else
    result = a == b;
end
end

function value = realPath(filePath)
value = string(filePath.toRealPath(javaArray('java.nio.file.LinkOption',0)).toString());
end

function equal = sameBytes(first,second)
equal = false;
if ~second.isFile() || first.length() ~= second.length()
    return;
end
count = double(first.length());
equal = isequal(readBytes(first,count),readBytes(second,count));
end

function bytes = readBytes(file,count)
[fid,message] = fopen(char(file.getPath()),'rb');
assert(fid >= 0,'guiResolveImage:ReadFailed','Could not read image bytes. %s',message);
closeFile = onCleanup(@() fclose(fid));
[bytes,readCount] = fread(fid,Inf,'*uint8');
assert(readCount == count,'guiResolveImage:FileChanged','An image changed while it was being checked.');
end
