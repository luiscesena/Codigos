function [EPR_cell, EPR_cond] = termo_computeEPR(J_cell, D_cell, P, ...
    edges_cond, subVars, cellFields)
% Calcula la tasa de producción de entropía (EPR) por célula:
%   EPR = integral[ J²/(D·P) ] dx   (suma de Riemann sobre bins).
% Retorna EPR_cell{k,i} (escalar) y EPR_cond(k) (promedio por condición).
% El denominador D·P tiene un suelo relativo: floorRel * max(D·P) de cada célula.
floorRel = 1e-6;   % <- parámetro del suelo (fracción del máximo de D·P)

EPR_cell = cell(numel(subVars), size(J_cell, 2));
EPR_cond = nan(numel(subVars), 1);
for k = 1:numel(subVars)
    edges_k  = edges_cond.(subVars{k});
    dx_bins  = diff(edges_k);
    EPR_temp = [];
    for i = 1:numel(cellFields{k})
        if isempty(J_cell{k,i}) || isempty(D_cell{k,i}) || isempty(P{k,i})
            continue;
        end
        denom    = D_cell{k,i} .* P{k,i};
        denomMax = max(denom, [], 'omitnan');
        if isempty(denomMax) || ~isfinite(denomMax) || denomMax <= 0
            continue;
        end
        denom    = max(denom, floorRel * denomMax);   % suelo relativo
        EPR_bins      = (J_cell{k,i}.^2) ./ denom;
        EPR_cell{k,i} = sum(EPR_bins .* dx_bins, 'omitnan');
        EPR_temp      = [EPR_temp; EPR_cell{k,i}];
    end
    EPR_cond(k) = mean(EPR_temp, 'omitnan');
end
fprintf('Resultados de Producción de Entropía (EPR):\n');
for k = 1:numel(subVars)
    fprintf('  Condición %s: %.4f\n', subVars{k}, EPR_cond(k));
end
end