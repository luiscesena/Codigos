function [a_cell, D_cell] = termo_computeDriftDiffusion(dx, idxBins, ...
    edges_cond, subVars, cellFields, dt)
% Calcula la deriva local a(x) = <dx>/dt y la difusión local
% D(x) = Var(dx)/(2*dt) para cada bin, condición y célula.
% Requiere mínimo 10 puntos por bin. Rellena NaN por interpolación lineal.

a_cell = cell(numel(subVars), size(dx, 2));
D_cell = cell(numel(subVars), size(dx, 2));

for k = 1:numel(subVars)
    edges_k = edges_cond.(subVars{k});
    nBins_k = numel(edges_k) - 1;

    for i = 1:numel(cellFields{k})
        a_cell{k,i} = nan(1, nBins_k);
        D_cell{k,i} = nan(1, nBins_k);

        for b = 1:nBins_k
            idx = idxBins{k}{b}{i};
            if isempty(idx) || numel(idx) < 10
                continue;
            end
            dx_bin         = dx{k,i}(idx);
            a_cell{k,i}(b) = mean(dx_bin) / dt;
            D_cell{k,i}(b) = var(dx_bin, 1) / (2 * dt);
        end

        a_cell{k,i} = fillmissing(a_cell{k,i}, 'linear', 'EndValues', 'nearest');
        D_cell{k,i} = fillmissing(D_cell{k,i}, 'linear', 'EndValues', 'nearest');
        D_cell{k,i}(D_cell{k,i} <= 0 | ~isfinite(D_cell{k,i})) = eps;
    end
end

end