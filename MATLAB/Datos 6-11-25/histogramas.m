function histogramas(data)
% HISTOGRAMAS_AUTO: Genera histogramas Mean Anisotropy TODAS condiciones
% VERSIÓN ULTRA-ROBUSTA: Loop manual sin cell2mat

if ~isfield(data, 'Anisotropy'), error('Requiere data.Anisotropy'); end

cfg.conditionColors = [0 0 1; 1 0 0; 0 0.7 0.7; 0.5 0 0.5; 1 0.5 0];
bins_complete = 40; bins_cells = 12;

conditions = fieldnames(data.Anisotropy);
fprintf('Condiciones detectadas: %s\n', strjoin(conditions, ', '));

means_complete = struct(); 
means_cells = struct();

for ci = 1:numel(conditions)
    cond = conditions{ci};
    if ~isfield(data.Anisotropy.(cond), 'valores'), continue; end
    cells = fieldnames(data.Anisotropy.(cond).valores);
    cond_means = []; 
    cond_cellmeans = [];
    
    for i = 1:numel(cells)
        T = data.Anisotropy.(cond).valores.(cells{i});
        if ~ismember('Mean', T.Properties.VariableNames), continue; end
        
        % *** SOLUCIÓN: Loop manual sin cell2mat ***
        vals_cell = T.Mean;
        vals_num = [];
        if iscell(vals_cell)
            for k = 1:length(vals_cell)
                val = vals_cell{k};
                if isnumeric(val) && ~isnan(val)
                    vals_num(end+1) = double(val);
                end
            end
        else
            vals_num = double(vals_cell);
            vals_num = vals_num(~isnan(vals_num));
        end
        
        if isempty(vals_num), continue; end
        cond_means = [cond_means; vals_num(:)];
        cond_cellmeans(end+1) = mean(vals_num);
    end
    
    if ~isempty(cond_means)
        means_complete.(cond) = cond_means;
        means_cells.(cond) = cond_cellmeans;
    end
end

% ---------------- FIGURA 1: Histograma Completo ----------------
figure('Name', '1. Histograma Completo'); hold on;
leg_names = {}; leg_handles = [];
for ci = 1:numel(conditions)
    cond = conditions{ci};
    if ~isfield(means_complete, cond), continue; end
    color = cfg.conditionColors(min(ci, size(cfg.conditionColors,1)), :);
    h = histogram(means_complete.(cond), bins_complete, ...
                  'FaceColor', color, 'FaceAlpha', 0.6, 'EdgeColor', 'none');
    leg_names{end+1} = sprintf('%s (n=%d)', cond, numel(means_complete.(cond)));
    leg_handles(end+1) = h;
end
legend(leg_handles, leg_names, 'Location', 'best');
xlabel('Mean Anisotropy'); ylabel('Frecuencia');
title('Histograma Completo: Todas Condiciones');
grid on; hold off;

% ---------------- FIGURA 2: Media por Célula ----------------
figure('Name', '2. Media por Célula'); hold on;
leg_names = {}; leg_handles = [];
for ci = 1:numel(conditions)
    cond = conditions{ci};
    if ~isfield(means_cells, cond), continue; end
    color = cfg.conditionColors(min(ci, size(cfg.conditionColors,1)), :);
    h = histogram(means_cells.(cond), bins_cells, ...
                  'FaceColor', color, 'FaceAlpha', 0.7, 'EdgeColor', 'none');
    leg_names{end+1} = sprintf('%s (n=%d)', cond, numel(means_cells.(cond)));
    leg_handles(end+1) = h;
end
legend(leg_handles, leg_names, 'Location', 'best');
xlabel('Mean por Célula'); ylabel('Frecuencia');
title('Media por Célula: Todas Condiciones');
grid on; hold off;

% ---------------- FIGURA 3: Densidad PDF ----------------
figure('Name', '3. Densidad PDF'); hold on;
leg_names = {}; leg_handles = [];
for ci = 1:numel(conditions)
    cond = conditions{ci};
    if ~isfield(means_complete, cond), continue; end
    color = cfg.conditionColors(min(ci, size(cfg.conditionColors,1)), :);
    h = histogram(means_complete.(cond), bins_complete, 'Normalization', 'pdf', ...
                  'FaceColor', color, 'FaceAlpha', 0.6, 'EdgeColor', 'none');
    leg_names{end+1} = sprintf('%s (n=%d)', cond, numel(means_complete.(cond)));
    leg_handles(end+1) = h;
end
legend(leg_handles, leg_names, 'Location', 'best');
xlabel('Mean Anisotropy'); ylabel('Densidad');
title('Densidad Probabilidad (área=1 cada curva)');
grid on; hold off;

% ---------------- ESTADÍSTICAS ----------------
stats_text = {'=== ESTADÍSTICAS ANISOTROPÍA MEAN ==='; ''};
for cond = fieldnames(means_complete)'
    cond = cond{1};
    mu_c = mean(means_complete.(cond)); 
    sd_c = std(means_complete.(cond));
    mu_cell = mean(means_cells.(cond)); 
    sd_cell = std(means_cells.(cond));
    stats_text{end+1} = sprintf('COMPLETO %s: n=%d, μ=%.4f ± %.4f', cond, numel(means_complete.(cond)), mu_c, sd_c);
    stats_text{end+1} = sprintf('POR CÉLULA %s: n=%d, μ=%.4f ± %.4f', cond, numel(means_cells.(cond)), mu_cell, sd_cell);
    stats_text{end+1} = '';
end

% KS-test pairwise
cond_list = fieldnames(means_complete);
if numel(cond_list) >= 2
    stats_text{end+1} = 'KS-TESTS (p-valores pairwise):';
    for i = 1:numel(cond_list)-1
        for j = i+1:numel(cond_list)
            c1 = cond_list{i}; 
            c2 = cond_list{j};
            if numel(means_complete.(c1)) > 5 && numel(means_complete.(c2)) > 5
                [~, p] = kstest2(means_complete.(c1), means_complete.(c2));
                stats_text{end+1} = sprintf('  %s vs %s: p=%.3f (%.0f%% diferente)', c1, c2, p, 100*(1-p));
            end
        end
    end
end

figure('Name','Estadísticas Anisotropy Mean', 'Position',[400 50 600 500], 'Color','white');
uicontrol('Style','text', 'Units','normalized', 'Position',[0.05 0.05 0.9 0.9], ...
          'String', stats_text, 'FontSize',11, 'HorizontalAlignment','left', ...
          'BackgroundColor','white');

fprintf('¡Histogramas generados para %d condiciones!\n', numel(cond_list));
end
