function plot_flux(J_cell, edges_cond, subVars, cellFields)
colors        = [0 0 1; 1 0 0; 0 1 0];
figure; hold on;
legendHandles = gobjects(1, numel(subVars));

for k = 1:numel(subVars)
    edges_k = edges_cond.(subVars{k});
    xmid_k  = 0.5 * (edges_k(1:end-1) + edges_k(2:end));
    Jmat    = [];
    for i = 1:numel(cellFields{k})
        if ~isempty(J_cell{k,i}), Jmat = [Jmat; J_cell{k,i}]; end
    end
    if isempty(Jmat), continue; end
    J_mean = mean(Jmat, 1, 'omitnan');
    h = plot(xmid_k, J_mean, 'Color', colors(k,:), 'LineWidth', 2, ...
        'DisplayName', subVars{k});
    legendHandles(k) = h;
end

grid on; hold off;
title('Probability flux (mean ± SEM)');
xlabel('Anisotropy', 'FontSize', 14); ylabel('value (A.U.)', 'FontSize', 14);
legend(legendHandles, 'Location', 'best');
end