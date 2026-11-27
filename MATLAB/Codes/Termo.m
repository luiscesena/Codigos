function Termo (data)
%LA DIFERENCIA CON ANALISIS TERMODINAMICO ES QUE PARA LA SECCION "DYNAMICS"
% AQUI SE CONSIDERA UN BIN (Y EDGES) ESPECIFICO POR CONDICION, NO TODO EN
% UNO, ES DECIR, QUE EN LOS CALCULOS DE PROBABILIDAD (P), FLUJO (J),
% DIFUSION (D), ETC, ASI COMO LAS GRAFICAS, CADA CONDICION TIENE SU EJE X
% EN LUGAR DE TENER UN SOLO EJE PARA TODAS LAS CONDICIONES. 

K_b = 1.380649e-23; % Constante de Boltzman
dt  = 0.070;        % segs
Overlap=30; %Amount of overlapping in temporal analysis. It is considered as a percentage. 

%% ===== BLOQUE 1: Potencial efectivo U(x) para Anisotropy y MSD =====
topFields = fieldnames(data); % {'Anisotropy','MSD'}

for j = 1:numel(topFields)
    [celulas_j, cellFields_j, subVars_j, all_means_j, xmid_cond_j] = ...
        termo_readConditions(data, topFields{j});

    [U, deltaU] = termo_computePotential(all_means_j, subVars_j, xmid_cond_j);

    plot_potential(U, deltaU, xmid_cond_j, subVars_j, topFields{j});
end

%% ===== BLOQUE 2: Dinámica (solo Anisotropy) =====
[celulas, cellFields, subVars, all_means_k] = ...
    termo_readConditions(data, 'Anisotropy');

[edges_cond, xmid_cond, nBins] = ...
    termo_buildGrid(all_means_k, subVars);

[vals, dx, x0] = termo_extractIncrements(celulas, cellFields, subVars);

idxBins = termo_binTrajectories(x0, edges_cond, subVars, cellFields);

[a_cell, D_cell] = termo_computeDriftDiffusion(dx, idxBins, edges_cond, ...
                       subVars, cellFields, dt);

[J_cell, P] = termo_computeFlux(celulas, cellFields, subVars, ...
                  edges_cond, a_cell, D_cell);

plot_flux(J_cell, edges_cond, subVars, cellFields);

[EPR_cell, EPR_cond] = termo_computeEPR(J_cell, D_cell, P, ...
                           edges_cond, subVars, cellFields);

plot_EPR_bar(EPR_cond, subVars);

%% ===== BLOQUE 3: Dinámica temporal (ventanas deslizantes) =====
[a_cell_w, D_cell_w, P_w, J_cell_w, edges_cond_w, xmid_cond_w, ...
 N_Window, N_step, WinSize] = ...
    termo_temporalWindows(data, celulas, cellFields, subVars, ...
                          all_means_k, dt,Overlap);

[J_mean_cond, J_std_cond, J_sem_cond] = ...
    termo_meanTemporalFlux(J_cell_w, cellFields, subVars, ...
                           N_Window, xmid_cond_w);

time_w = termo_computeTimeAxis(N_Window, N_step, WinSize);

plot_temporalFlux_heatmap(J_mean_cond, xmid_cond_w, time_w, subVars);

EPRx_cell_w = termo_temporalEPR(J_cell_w, D_cell_w, P_w, ...
                  cellFields, subVars, N_Window, xmid_cond_w);

EPRx_mean_cond = termo_meanTemporalEPR(EPRx_cell_w, cellFields, ...
                     subVars, N_Window, xmid_cond_w);

plot_EPR_heatmap(EPRx_mean_cond, xmid_cond_w, time_w, subVars);

EPR_total_cond = termo_integrateEPR(EPRx_mean_cond, xmid_cond_w, subVars);

plot_EPR_total(EPR_total_cond, time_w, subVars);

end
