function plot_temporalFlux_heatmap(J_mean_cond, xmid_cond_w, time_w, subVars)
nCond = numel(subVars);

global_max = 0;
for j_cond = 1:nCond
    if ~isempty(J_mean_cond{j_cond})
        global_max = max(global_max, max(abs(J_mean_cond{j_cond}(:)), [], 'omitnan'));
    end
end
if global_max == 0, global_max = 1; end

for j_cond = 1:nCond
    Jnorm = J_mean_cond{j_cond} ./ global_max;
    figure('Color', 'w');
    imagesc(xmid_cond_w.(subVars{j_cond}), time_w, Jnorm);
    set(gca, 'YDir', 'normal');
    colorbar; caxis([-1, 1]);
    xlabel('Anisotropía (x)'); ylabel('Tiempo (Frames)');
    title(['Flujo temporal promedio normalizado: ' subVars{j_cond}]);
end
end