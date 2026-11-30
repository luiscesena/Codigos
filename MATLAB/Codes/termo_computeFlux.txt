function [J_cell, P] = termo_computeFlux(celulas, cellFields, subVars, ...
    edges_cond, a_cell, D_cell)
% Estima P(x) por KDE sobre los centros de bin de cada condición.
% Calcula el flujo de probabilidad J = a·P - ∂x(D·P)  (Fokker-Planck).

P      = cell(numel(subVars), size(a_cell, 2));
J_cell = cell(numel(subVars), size(a_cell, 2));

for k = 1:numel(subVars)
    edges_k = edges_cond.(subVars{k});
    xmid_k  = 0.5 * (edges_k(1:end-1) + edges_k(2:end)); % centros de bin

    for i = 1:numel(cellFields{k})
        anisotropy = celulas{1,k}.(cellFields{k}{i}){:}.Mean;

        [f_k, ~] = ksdensity(anisotropy, xmid_k);
        P{k,i}   = f_k;   % SIN suelo en la version original

        DP          = D_cell{k,i} .* P{k,i};
        J_cell{k,i} = a_cell{k,i} .* P{k,i} - gradient(DP, xmid_k);
    end
end

end