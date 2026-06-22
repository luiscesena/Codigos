function plot_potential(U, deltaU, xmid_cond, subVars, topField)
colors = [0 0 1; 1 0 0; 0 1 0];

% U(x)
figure('Name', sprintf('U(x) - %s', topField));
hold on;
leg = gobjects(0);
for k = 1:numel(subVars)
    if all(isnan(U.(subVars{k}))), continue; end
    h = plot(xmid_cond.(subVars{k}), U.(subVars{k}), ...
        'LineWidth', 2, 'Color', colors(k,:), 'DisplayName', subVars{k});
    leg(end+1) = h;
end
xlabel(topField); ylabel('U(x)/KbT');
title(sprintf('Effective Potential U(x) - %s', topField));
grid on; legend(leg, 'Location', 'best'); hold off;

% ΔU barras
figure('Name', sprintf('Barreras - %s', topField));
nSub = numel(subVars);
hBar = bar(1:nSub, deltaU, 0.7, 'FaceColor', 'flat');
hBar.CData = colors(1:nSub, :);
set(gca, 'XTick', 1:nSub, 'XTickLabel', subVars);
xlabel('Condición'); ylabel('\Delta U/KbT');
title(sprintf('Barreras globales de U(x) - %s', topField)); grid on;

fprintf('=== %s ===\n', topField);
for k = 1:numel(subVars)
    if ~isnan(deltaU(k))
        fprintf('  %s: ΔU = %.3f\n', subVars{k}, deltaU(k));
    end
end
end