function EPRx_mean_cond = termo_meanTemporalEPR(EPRx_cell_w, cellFields, ...
    subVars, N_Window, xmid_cond_w)
% Promedia EPRx sobre células por condición → EPRx_mean_cond{j_cond}
% de tamaño N_Window × nBins_k. Normaliza por el máximo global.

nCond          = numel(subVars);
EPRx_mean_cond = cell(nCond, 1);

for j_cond = 1:nCond
    nCell   = numel(cellFields{j_cond});
    nBins_k = numel(xmid_cond_w.(subVars{j_cond}));
    EPR_stack = nan(nCell, N_Window, nBins_k);

    for k = 1:nCell
        for w = 1:N_Window
            EPR_stack(k, w, :) = EPRx_cell_w{j_cond, k, w};
        end
    end
    EPRx_mean_cond{j_cond} = squeeze(mean(EPR_stack, 1, 'omitnan'));
end

% Normalización por el máximo global entre condiciones
global_max_EPR = 0;
for j_cond = 1:nCond
    if ~isempty(EPRx_mean_cond{j_cond})
        global_max_EPR = max(global_max_EPR, ...
            max(EPRx_mean_cond{j_cond}(:), [], 'omitnan'));
    end
end
if ~isfinite(global_max_EPR) || global_max_EPR <= 0
    global_max_EPR = 1;
end

for j_cond = 1:nCond
    EPRx_mean_cond{j_cond} = EPRx_mean_cond{j_cond} ./ global_max_EPR;
end

end