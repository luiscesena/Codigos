function time_w = termo_computeTimeAxis(N_Window, N_step, WinSize)
% Calcula el centro temporal (en frames) de cada ventana deslizante.

time_w = nan(N_Window, 1);
for w = 1:N_Window
    idx_start = (w-1) * N_step + 1;
    time_w(w) = idx_start + (WinSize - 1) / 2;
end

end