function [edges_cond, xmid_cond, nBins] = ...
    termo_buildGrid(all_means_k, subVars)
% Construye edges y xmid propios por condición usando la regla de
% Freedman-Diaconis (FD) para determinar nBins óptimo.
% Usa el máximo de nBins entre todas las condiciones para consistencia.

nBins_per_cond = cell(1, numel(subVars));
figure_temp = figure('Visible', 'off');

for k = 1:numel(subVars)
    h_fd = histogram(all_means_k{k}, 'BinMethod', 'fd', 'Visible', 'off');
    nBins_per_cond{k} = h_fd.NumBins;
end
close(figure_temp);

nBins      = max(cell2mat(nBins_per_cond));
edges_cond = struct();
xmid_cond  = struct();

for k = 1:numel(subVars)
    x_lo = quantile(all_means_k{k}, 0.05);
    x_hi = quantile(all_means_k{k}, 0.95);
    edges_cond.(subVars{k}) = linspace(x_lo, x_hi, nBins + 1);
    xmid_cond.(subVars{k})  = linspace(x_lo, x_hi, 500);
end

end