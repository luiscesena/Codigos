function [a_cell, D_cell] = termo_computeDriftDiffusionPooled(dx, idxBins, ...
    edges_cond, subVars, cellFields, dt)
% a(x) y D(x) con todas las células de la condición juntas.
minPts = 30;
a_cell = cell(numel(subVars), size(dx, 2));
D_cell = cell(numel(subVars), size(dx, 2));

for k = 1:numel(subVars)
    nBins_k = numel(edges_cond.(subVars{k})) - 1;
    a_pool  = nan(1, nBins_k);
    D_pool  = nan(1, nBins_k);
    for b = 1:nBins_k
        dx_all = [];
        for i = 1:numel(cellFields{k})
            idx = idxBins{k}{b}{i};
            if isempty(idx), continue; end
            tmp    = dx{k,i}(idx);
            dx_all = [dx_all; tmp(:)];
        end
        if numel(dx_all) < minPts, continue; end
        a_pool(b) = mean(dx_all) / dt;
        D_pool(b) = var(dx_all, 1) / (2 * dt);
    end
    a_pool = fillmissing(a_pool, 'linear', 'EndValues', 'nearest');
    D_pool = fillmissing(D_pool, 'linear', 'EndValues', 'nearest');
    D_pool(D_pool <= 0 | ~isfinite(D_pool)) = eps;
    for i = 1:numel(cellFields{k})
        a_cell{k,i} = a_pool;
        D_cell{k,i} = D_pool;
    end
end
end