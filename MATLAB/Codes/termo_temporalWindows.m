function [a_cell_w, D_cell_w, P_w, J_cell_w, edges_cond_w, xmid_cond_w, ...
    N_Window, N_step, WinSize] = ...
    termo_temporalWindows(data, celulas, cellFields, subVars, all_means_k, dt,Overlap)
% Calcula a, D, P y J en ventanas temporales deslizantes por condición/célula.
% WinSize = N_frames/5; N_step = 30 frames; nBins_w = 12.

N_frames = numel(data.Anisotropy.Living.cell1{:}.Frame);
WinSize  = numel(celulas{2}.cell1{:}.Frame) / 5;
N_step   = round(WinSize*(1-Overlap/100));
N_Window = floor((N_frames - WinSize) / N_step) + 1;
nBins_per_cond = zeros(1, numel(subVars));
for k = 1:numel(subVars)
    x    = all_means_k{k};
    n    = numel(x);
    h_fd = 2 * iqr(x) * n^(-1/3);
    x_lo = quantile(x, 0.05);
    x_hi = quantile(x, 0.95);
    if h_fd > 0
        nBins_per_cond(k) = ceil((x_hi - x_lo) / h_fd);
    end
end
nBins_w = max(nBins_per_cond);
% Grids propios por condición para ventanas
edges_cond_w = struct();
xmid_cond_w  = struct();
for k = 1:numel(subVars)
    x_lo = quantile(all_means_k{k}, 0.05);
    x_hi = quantile(all_means_k{k}, 0.95);
    edges_cond_w.(subVars{k}) = linspace(x_lo, x_hi, nBins_w + 1);
    xmid_cond_w.(subVars{k}) = 0.5 * (edges_cond_w.(subVars{k})(1:end-1) + ...
        edges_cond_w.(subVars{k})(2:end));
end

% Inicializar variables
a_cell_w = cell(numel(subVars), size(celulas, 2), N_Window);
D_cell_w = cell(numel(subVars), size(celulas, 2), N_Window);
P_w      = cell(numel(subVars), size(celulas, 2), N_Window);
J_cell_w = cell(numel(subVars), size(celulas, 2), N_Window);

for j_cond = 1:numel(subVars)
    edges_k = edges_cond_w.(subVars{j_cond});
    xmid_k  = xmid_cond_w.(subVars{j_cond});
    nBins_k = numel(xmid_k);

    for k = 1:numel(cellFields{j_cond})
        anisotropy_all = celulas{1,j_cond}.(cellFields{j_cond}{k}){:}.Mean;

        for w = 1:N_Window
            idx_start      = (w-1) * N_step + 1;
            idx_end        = idx_start + WinSize - 1;
            anisotropy_win = anisotropy_all(idx_start:idx_end);

            dx_win = diff(anisotropy_win);
            x0_win = anisotropy_win(1:end-1);

            a_local = nan(1, nBins_k);
            D_local = nan(1, nBins_k);

            [f_win, ~] = ksdensity(anisotropy_win, xmid_k);
            P_local    = max(f_win, 1e-8);

            for b = 1:nBins_k
                if b < nBins_k
                    idx_bin = find(x0_win >= edges_k(b) & x0_win < edges_k(b+1));
                else
                    idx_bin = find(x0_win >= edges_k(b) & x0_win <= edges_k(b+1));
                end
                if isempty(idx_bin) || numel(idx_bin) < 3
                    continue;
                end
                dx_bin_w   = dx_win(idx_bin);
                a_local(b) = mean(dx_bin_w) / dt;
                D_local(b) = var(dx_bin_w, 1) / (2 * dt);
            end

            a_local = fillmissing(a_local, 'linear', 'EndValues', 'nearest');
            D_local = fillmissing(D_local, 'linear', 'EndValues', 'nearest');
            D_local(D_local <= 0 | ~isfinite(D_local)) = eps;

            DP_local = D_local .* P_local;

            a_cell_w{j_cond, k, w} = a_local;
            D_cell_w{j_cond, k, w} = D_local;
            P_w{j_cond, k, w}      = P_local;
            J_cell_w{j_cond, k, w} = a_local .* P_local - gradient(DP_local, xmid_k);
        end
    end
end

end