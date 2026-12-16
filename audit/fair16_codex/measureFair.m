function r=measureFair(id,method,b,g,sec)
r=struct('id',id,'method',method,'gt',nnz(g),'tp',nnz(g&b),'fp',nnz(~g&b),'n',nnz(b),'sec',sec);
end
