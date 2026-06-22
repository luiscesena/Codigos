function [celulas, cellFields, subVars, all_means_k, xmid_cond] = ...
    termo_readConditions(data, topField)
% Lee condiciones (Fixed, Living, FCCP), extrae celulas, cellFields,
% acumula todos los Mean por condición y construye xmid_cond (500 pts, KDE).

sub     = data.(topField);
subVars = sub.Properties.VariableNames; % {'Fixed','Living','FCCP'}

celulas    = cell(1, numel(subVars));
cellFields = cell(1, numel(subVars));

for k = 1:numel(subVars)
    celulas{1,k} = sub.(subVars{k});
    flds         = fieldnames(celulas{1,k});
    cellFields{k} = flds(startsWith(flds, 'cell'));
end

% Acumular todos los Mean por condición
all_means_k = cell(1, numel(subVars));
xmid_cond   = struct();

for k = 1:numel(subVars)
    all_means_k{k} = [];
    for i = 1:numel(cellFields{k})
        vals = celulas{1,k}.(cellFields{k}{i}){:}.Mean;
        all_means_k{k} = [all_means_k{k}; vals(:)];
    end
    x_lo = quantile(all_means_k{k}, 0.05);
    x_hi = quantile(all_means_k{k}, 0.95);
    xmid_cond.(subVars{k}) = linspace(x_lo, x_hi, 500);
end

end