function plots(data)
% Grafica Mean vs Frame para todas las células, condiciones y métricas.
% Reutiliza termo_readConditions para inicialización.

topFields = fieldnames(data);
colors    = [0 0 1; 1 0 0; 0 1 0];

% Obtener subVars una sola vez (igual para todos los topFields)
[~, ~, subVars, ~, ~] = termo_readConditions(data, topFields{1});

% Poblar celulas y cellFields para todos los topFields
celulas    = cell(numel(topFields), numel(subVars));
cellFields = cell(1, numel(subVars));
for j = 1:numel(topFields)
    [celulas_j, cellFields_j, ~, ~, ~] = termo_readConditions(data, topFields{j});
    celulas(j,:) = celulas_j;
    cellFields   = cellFields_j;
end

%% Plotting
for j = 1:numel(topFields)
    figure;
    legendHandles = gobjects(1, numel(subVars));

    for k = 1:numel(subVars)
        for i = 1:numel(cellFields{k})
            xaxis = celulas{j,k}.(cellFields{k}{i}){:}.Frame;
            yaxis = celulas{j,k}.(cellFields{k}{i}){:}.Mean;
            h = plot(xaxis, yaxis, 'Color', colors(k,:), 'LineWidth', 1, ...
                     'LineStyle', '-', 'DisplayName', subVars{k});
            hold on;
            if i == 1
                legendHandles(k) = h;
            else
                set(h, 'HandleVisibility', 'off');
            end
        end
    end

    grid on;
    hold off;
    title(topFields{j});
    if j == 1
        xlabel(celulas{j,k}.(cellFields{k}{1}){:}.Properties.VariableNames{1}, 'FontSize', 14);
    else
        xlabel('n', 'FontSize', 14);
    end
    ylabel([topFields{j}, ' value (A.U.)'], 'FontSize', 14);
    legend(legendHandles, 'Location', 'best');
end

end