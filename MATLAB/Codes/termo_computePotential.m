function [U, deltaU] = termo_computePotential(all_means_k, subVars, xmid_cond)
% Estima P(x) con KDE para cada condición y calcula el potencial efectivo
% U(x) = -log(P), normalizado a 0. Retorna también la barrera ΔU = max(U).

U      = struct();
deltaU = zeros(numel(subVars), 1);

for k = 1:numel(subVars)
    [f, ~] = ksdensity(all_means_k{k}, xmid_cond.(subVars{k}));
    P      = max(f, 1e-8);
    U.(subVars{k})  = -log(P);
    U.(subVars{k})  = U.(subVars{k}) - min(U.(subVars{k})); % normalizar a 0
    deltaU(k)       = max(U.(subVars{k}));
end

end