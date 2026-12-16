function show(S)
% transpose print
v=S.Properties.VariableNames;for i=2:numel(v),fprintf('%-10s',v{i});for j=1:height(S),x=S.(v{i})(j);if x==fix(x),fprintf('%12d',x);else,fprintf('%12.4f',x);end,end,fprintf('\n');end
end
