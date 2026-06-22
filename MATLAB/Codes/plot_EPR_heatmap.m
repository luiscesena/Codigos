function plot_EPR_heatmap(EPRx_mean_cond, xmid_cond_w, time_w, subVars)
for j_cond = 1:numel(subVars)
    figure('Color', 'w');
    imagesc(xmid_cond_w.(subVars{j_cond}), time_w, EPRx_mean_cond{j_cond});
    set(gca, 'YDir', 'normal');
    colorbar; caxis([0, 1]);
    xlabel('Anisotropy'); ylabel('Time (frames)');
    title(['Local EPR heatmap (normalized) - ' subVars{j_cond}]);
    colormap(turbo);
end
end