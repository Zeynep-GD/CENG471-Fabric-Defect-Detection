function g=readGT(row,sz)
g=false(sz);if row.is_defective,g=imread(row.mask_path)>0;end
end
