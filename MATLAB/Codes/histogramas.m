function histogramas(data)
% Genera curvas KDE (PDF) para Mean, Skew y Kurt de Anisotropy y MSD.
% Reutiliza termo_readConditions para inicialización y acumulación de datos.

topFields = fieldnames(data);
colors    = [0 0 1; 1 0 0; 0 1 0];
nPoints   = 1000;

% Obtener subVars una sola vez
[~, ~, subVars, ~, ~] = termo_readConditions(data, topFields{1});

% Poblar celulas y cellFields para todos los topFields
celulas    = cell(numel(topFields), numel(subVars));
cellFields = cell(1, numel(subVars));
all_means  = cell(numel(topFields), numel(subVars)); % all_means{j,k}

for j = 1:numel(topFields)
    [celulas_j, cellFields_j, ~, all_means_k, ~] = ...
        termo_readConditions(data, topFields{j});
    celulas(j,:)   = celulas_j;
    cellFields     = cellFields_j;
    for k = 1:numel(subVars)
        all_means{j,k} = all_means_k{k};
    end
end

%% Figura 1 — KDE por frames (todos los datos concatenados por condición)
for j = 1:numel(topFields)
    figure; hold on;
    for k = 1:numel(subVars)
        [f, xi] = ksdensity(all_means{j,k}, 'NumPoints', nPoints);
        fill(xi, f, colors(k,:), 'FaceAlpha', 0.15, 'EdgeColor', 'none');
        plot(xi, f, 'Color', colors(k,:), 'LineWidth', 2);
    end
    title(['KDE of ', topFields{j}, ' (PDF) — all frames']);
    xlabel(topFields{j}); ylabel('Density'); grid on;
    lh = makeLegendPatches(colors, subVars);
    legend(lh, subVars, 'Interpreter', 'none');
    hold off;
end

%% Figura 2 — KDE de medias por célula
for j = 1:numel(topFields)
    figure; hold on;
    for k = 1:numel(subVars)
        allMeans = zeros(1, numel(cellFields{k}));
        for i = 1:numel(cellFields{k})
            allMeans(i) = mean(celulas{j,k}.(cellFields{k}{i}){:}.Mean);
        end
        if numel(allMeans) > 1
            [f, xi] = ksdensity(allMeans, 'NumPoints', nPoints);
            fill(xi, f, colors(k,:), 'FaceAlpha', 0.15, 'EdgeColor', 'none');
            plot(xi, f, 'Color', colors(k,:), 'LineWidth', 2);
            swarmchart(allMeans, repmat(-max(f)*0.10, size(allMeans)), ...
                       40, colors(k,:), 'filled', 'XJitter', 'none', ...
                       'MarkerFaceAlpha', 0.7);
        end
    end
    yl = ylim; ylim([yl(1) - abs(yl(2))*0.15, yl(2)]);
    title(['KDE of ', topFields{j}, ' (PDF) — per-cell means']);
    xlabel(topFields{j}); ylabel('Density'); grid on;
    lh = makeLegendPatches(colors, subVars);
    legend(lh, subVars, 'Interpreter', 'none');
    hold off;
end

%% Figura 3 — KDE de Skew (solo Anisotropy, j=1)
figure; hold on;
for k = 1:numel(subVars)
    allSkew = [];
    for i = 1:numel(cellFields{k})
        allSkew = [allSkew; celulas{1,k}.(cellFields{k}{i}){:}.Skew];
    end
    [f, xi] = ksdensity(allSkew, 'NumPoints', nPoints);
    fill(xi, f, colors(k,:), 'FaceAlpha', 0.15, 'EdgeColor', 'none');
    plot(xi, f, 'Color', colors(k,:), 'LineWidth', 2);
end
title('KDE of Skew (PDF) — per frame');
xlabel('Skew'); ylabel('Density'); grid on;
lh = makeLegendPatches(colors, subVars);
legend(lh, subVars, 'Interpreter', 'none');
hold off;

%% Figura 4 — KDE de Kurt (solo Anisotropy, j=1)
figure; hold on;
for k = 1:numel(subVars)
    allKurt = [];
    for i = 1:numel(cellFields{k})
        allKurt = [allKurt; celulas{1,k}.(cellFields{k}{i}){:}.Kurt];
    end
    [f, xi] = ksdensity(allKurt, 'NumPoints', nPoints);
    fill(xi, f, colors(k,:), 'FaceAlpha', 0.15, 'EdgeColor', 'none');
    plot(xi, f, 'Color', colors(k,:), 'LineWidth', 2);
end
title('KDE of Kurt (PDF) — per frame');
xlabel('Kurt'); ylabel('Density'); grid on;
lh = makeLegendPatches(colors, subVars);
legend(lh, subVars, 'Interpreter', 'none');
hold off;

end

% -------------------------------------------------------------------------
% Función auxiliar local: genera patches invisibles para la leyenda
% -------------------------------------------------------------------------
function lh = makeLegendPatches(colors, subVars)
    lh = gobjects(1, numel(subVars));
    for k = 1:numel(subVars)
        lh(k) = patch(NaN, NaN, colors(k,:), 'Visible', 'off');
    end
end