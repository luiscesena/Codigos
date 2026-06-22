function [J_mean_cond, J_std_cond, J_sem_cond] = ...
    termo_meanTemporalFlux(J_cell_w, cellFields, subVars, N_Window, xmid_cond_w)
% Promedia el flujo temporal J sobre células, manteniendo la dimensión
% de ventana temporal y bin. Retorna media, std y SEM por condición.

nCond       = numel(subVars);
J_mean_cond = cell(nCond, 1);
J_std_cond  = cell(nCond, 1);
J_sem_cond  = cell(nCond, 1);

for j_cond = 1:nCond
    nCell   = numel(cellFields{j_cond});
    nBins_k = numel(xmid_cond_w.(subVars{j_cond}));
    J_stack = nan(nCell, N_Window, nBins_k);

    for k = 1:nCell
        for w = 1:N_Window
            if ~isempty(J_cell_w{j_cond, k, w})
                J_stack(k, w, :) = J_cell_w{j_cond, k, w};
            end
        end
    end

    J_mean_cond{j_cond} = squeeze(mean(J_stack, 1, 'omitnan'));
    J_std_cond{j_cond}  = squeeze(std(J_stack,  0, 1, 'omitnan'));
    J_sem_cond{j_cond}  = J_std_cond{j_cond} ./ sqrt(sum(~isnan(J_stack(:,1,1)), 1));
end

end