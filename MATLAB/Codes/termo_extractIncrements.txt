function [vals, dx, x0] = termo_extractIncrements(celulas, cellFields, subVars)
% Extrae la serie temporal de Mean por célula/condición y calcula
% los incrementos dx = x(t+1)-x(t) y los puntos de inicio x0 = x(t).

vals = {};
dx   = {};
x0   = {};

for k = 1:numel(subVars)
    for i = 1:numel(cellFields{k})
        vals{k,i} = celulas{1,k}.(cellFields{k}{i}){:}.Mean;
        dx{k,i}   = vals{k,i}(2:end) - vals{k,i}(1:end-1);
        x0{k,i}   = vals{k,i}(1:end-1);
    end
end

end