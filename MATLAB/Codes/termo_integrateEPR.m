function EPR_total_cond = termo_integrateEPR(EPRx_mean_cond, xmid_cond_w, subVars)
% Integra EPRx sobre bins (suma de Riemann) para obtener EPR total
% como función del tiempo. Retorna EPR_total_cond{j_cond} de longitud N_Window.

nCond          = numel(subVars);
EPR_total_cond = cell(nCond, 1);

for j_cond = 1:nCond
    dx_bin_size            = mean(diff(xmid_cond_w.(subVars{j_cond})));
    EPR_total_cond{j_cond} = sum(EPRx_mean_cond{j_cond}, 2, 'omitnan') * dx_bin_size;
end

end