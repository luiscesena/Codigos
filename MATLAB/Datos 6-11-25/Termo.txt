function Termo (data)
K_b = 1.380649e-23; % Constante de Boltzman
dt = 5; % segs
topFields = fieldnames(data); % {'Anisotropy','MSD'}
for j = 1:numel(topFields)
%% --- 1) Reading conditions and setting variables ---
sub = data.(topFields{j});
subVars = sub.Properties.VariableNames; % Fixed, Living, FCCP
% celulas{j,k} = estructura con cell1, cell2, ...
celulas = cell(numel(topFields), numel(subVars));
cellFields = cell(1, numel(subVars)); % {'cell1','cell2',...}
for k = 1:numel(subVars)
celulas{j,k} = data.(topFields{j}).(subVars{k});
flds = fieldnames(celulas{j,k});
isCellField = startsWith(flds, 'cell'); % solo campos tipo "cell1","cell2",...
cellFields{k} = flds(isCellField);
end
%% --- 2) Construir TODOS los Mean para fijar edges comunes ---
all_means_k={};
x_hi={};
x_lo={};
for k = 1:numel(subVars)
% Juntar todos los Mean de todas las células de esta condición
% (fixed, living, fccp, etc.)
all_means_k{k} = [];
for i = 1:numel(cellFields{k})
vals = celulas{j,k}.(cellFields{k}{i}){:}.Mean;
all_means_k{k} = [all_means_k{k}; vals(:)];
end
% if isempty(all_means_k)
% warning('Sin datos en %s - %s, se omite.', topFields{j}, subVars{k});
% U.(subVars{k}) = NaN(size(xmid));
% deltaU(k) = NaN;
% continue;
% end
% PDF estacionaria con KDE sobre el grid común (xmid)
% Se usan percentiles 5–95% del rango propio de cada condición
% para evitar artefactos de borde (densidad ~0 fuera del soporte)
x_lo{k} = quantile(all_means_k{k}, 0.05);
x_hi{k} = quantile(all_means_k{k}, 0.95);
xmid_k = linspace(x_lo{k}, x_hi{k}, 200); % grid propio por condición
% Guardamos el grid propio de cada condición para graficar
xmid_cond.(subVars{k}) = xmid_k;
end
%% --- 3) Calcular Pss(x) y U(x) por condición ---
U = struct();
deltaU = zeros(numel(subVars), 1);
for k = 1:numel(subVars)
[f,~] = ksdensity(all_means_k{k}, xmid_cond.(subVars{k})); % Kernel Density Estimation: PDF estimated in xmid_k
P = max(f, 1e-8); % valores mínimo 1e-8 para evitar log(0)
U.(subVars{k}) = -log(P); % Potencial efectivo por condición
U.(subVars{k}) = U.(subVars{k}) - min(U.(subVars{k})); % Normalizar a 0
% Barrera global: máximo del potencial normalizado
deltaU(k) = max(U.(subVars{k}));
end
%% --- Plotting ---
for f_dummy = 1:1 % Dummy for to collapse it
% --- Potential U(x) ---
figure('Name', sprintf('U(x) - %s', topFields{j}));
hold on;
colors = [0 0 1; 1 0 0; 0 1 0]; % colores distintos por condición
leg = gobjects(0); % array de objetos gráficos (plots, legends, etc.)
for k = 1:numel(subVars)
if all(isnan(U.(subVars{k})))
continue;
end
% Se usa xmid_cond (grid propio) para no graficar en zonas sin datos
h = plot(xmid_cond.(subVars{k}), U.(subVars{k}), ...
'LineWidth', 2, 'Color', colors(k,:), ...
'DisplayName', subVars{k});
leg(end+1) = h; % almacenamos el plot en el array
end
xlabel(topFields{j});
ylabel('U(x)/KbT');
title(sprintf('Effective Potential U(x) para %s', topFields{j}));
grid on;
if ~isempty(leg)
legend(leg, 'Location', 'best');
end
hold off;
% --- ΔU bar chart ---
figure('Name', sprintf('Barreras - %s', topFields{j}));
nSub = numel(subVars);
if size(colors, 1) < nSub
colors = repmat(colors(1,:), nSub, 1);
end
hBar = bar(1:nSub, deltaU, 0.7, 'FaceColor', 'flat');
hBar.CData = colors(1:nSub, :);
set(gca, 'XTick', 1:nSub, 'XTickLabel', subVars);
xlabel('Condición');
ylabel('\Delta U/KbT');
title(sprintf('Barreras globales de U(x) para %s', topFields{j}));
grid on;
% Imprimir por consola
fprintf('=== %s ===\n', topFields{j});
for k = 1:numel(subVars)
if ~isnan(deltaU(k))
fprintf(' %s: ΔU = %.3f\n', subVars{k}, deltaU(k));
end
end
fprintf('\n');
end % end dummy for
end % end for j (topFields)
%% =========================== Dynamics ===================================
% A partir de aquí trabajamos SOLO con Anisotropy (topFields{1})
% para calcular deriva local, difusión, flujo de probabilidad y EPR.
sub = data.Anisotropy;
subVars = sub.Properties.VariableNames; % Fixed, Living, FCCP
% celulas{1,k} = estructura con cell1, cell2, ...
celulas = cell(1, numel(subVars));
cellFields = cell(1, numel(subVars));
for k = 1:numel(subVars)
celulas{1,k} = data.Anisotropy.(subVars{k});
flds = fieldnames(celulas{1,k});
isCellField = startsWith(flds, 'cell');
cellFields{k} = flds(isCellField);
end
% Construir edges globales para la sección de dinámica
% (misma lógica que en la sección estática: todas las condiciones juntas)
all_means = [];
vals={};
for k = 1:numel(subVars)
for i = 1:numel(cellFields{k})
vals = celulas{1,k}.(cellFields{k}{i}){:}.Mean;
all_means = [all_means; vals(:)];
end
end
nBins = 12; % redefinición explícita para esta sección
range_all = range(all_means);
if range_all <= 0
range_all = 0.02;
end
xmin = min(all_means) - 0.1*range_all;
xmax = max(all_means) + 0.1*range_all;
edges = linspace(xmin, xmax, nBins+1); % Range for the plot split in nBins
xmid = 0.5*(edges(1:end-1) + edges(2:end)); % Half of the bin
% (Example: if edges=[0.3, 0.5, 0.7], xmid=[0.4, 0.6])
% Extraer vals, dx (incrementos) y x0 (punto inicial) por condición y célula
vals = {};
dx = {};
x0 = {};
for k = 1:numel(subVars)
for i = 1:numel(cellFields{k})
vals{k,i} = celulas{1,k}.(cellFields{k}{i}){:}.Mean; % todos los means
% En columnas: Fixed/Living/FCCP. En filas: células.
dx{k,i} = vals{k,i}(2:end) - vals{k,i}(1:end-1); % incrementos temporales
x0{k,i} = vals{k,i}(1:end-1); % punto inicial antes del incremento
end
end
% Recorre los bins definidos por 'edges' y obtiene para cada bin los índices
% de los valores en x0 que caen dentro del intervalo [edges(b), edges(b+1))
% Resultado: idxBins{b}{k,i} es un cell array por bin; dentro hay una cell
% por cada par (k,i) con los índices relativos a x0{k,i}.
idxBins = cell(nBins, 1);
for b = 1:nBins
eL = edges(b);
eR = edges(b+1);
idxPerCondition = cell(size(x0)); % mismo tamaño que x0 (k × i)
for k = 1:size(x0, 1)
for i = 1:numel(cellFields{k})
xi = x0{k,i};
if isempty(xi)
idxPerCondition{k,i} = [];
continue;
end
% Incluimos límite izquierdo y excluimos el derecho,
% salvo el último bin donde incluimos ambos para cubrir xmax.
if b < nBins
idx = find(xi >= eL & xi < eR);
else
idx = find(xi >= eL & xi <= eR);
end
idxPerCondition{k,i} = idx;
end
end
idxBins{b} = idxPerCondition;
end
%% =================== Deriva y difusión =========================
a_cell = cell(numel(subVars), size(x0,2)); % a_cell{k,i}(b)
D_cell = cell(numel(subVars), size(x0,2)); % D_cell{k,i}(b)
for k = 1:numel(subVars)
for i = 1:numel(cellFields{k})
a_cell{k,i} = nan(1, nBins);
D_cell{k,i} = nan(1, nBins);
for b = 1:nBins
idx = idxBins{b}{k,i}; % índices dentro de x0{k,i}
if isempty(idx) || numel(idx) < 5
continue; % poca estadística → dejamos NaN
end
dx_bin = dx{k,i}(idx); % incrementos que salen de ese bin
% Deriva local: incremento medio / dt
a_cell{k,i}(b) = mean(dx_bin) / dt;
% Difusión local: var(dx) / (2*dt)
D_cell{k,i}(b) = var(dx_bin, 1) / (2*dt);
end
% Rellenar huecos NaN por interpolación suave
a_cell{k,i} = fillmissing(a_cell{k,i}, 'linear', 'EndValues', 'nearest');
D_cell{k,i} = fillmissing(D_cell{k,i}, 'linear', 'EndValues', 'nearest');
D_cell{k,i}(D_cell{k,i} <= 0 | ~isfinite(D_cell{k,i})) = eps;
end
end
%% ============================= Flujo ================================
% Probabilidad por célula con KDE (consistente con U(x))
% Se evalúa sobre xmid (grid global) para que J tenga la misma longitud
% que a_cell y D_cell.
P = cell(numel(subVars), size(x0,2));
for k = 1:numel(subVars)
for i = 1:numel(cellFields{k})
anisotropy = celulas{1,k}.(cellFields{k}{i}){:}.Mean;
[f_k, ~] = ksdensity(anisotropy, xmid); % KDE sobre grid global
P{k,i} = max(f_k, 1e-8);
end
end
% Flujo de probabilidad: J = a·P - ∂x(D·P) (ecuación de Fokker-Planck)
J_cell = cell(numel(subVars), size(x0,2));
for k = 1:size(P, 1)
for i = 1:size(P, 2)
if isempty(P{k,i}) || isempty(a_cell{k,i}) || isempty(D_cell{k,i})
J_cell{k,i} = [];
continue;
end
DP = D_cell{k,i} .* P{k,i};
J_cell{k,i} = a_cell{k,i} .* P{k,i} - gradient(DP, xmid); % ecuación principal
% J_cell{k,i} = smoothdata(J_cell{k,i}, 'gaussian', 4); % suavizado opcional
end
end
% --- Gráfica de flujo por célula ---
for f_dummy = 1:1 % Dummy for to collapse it
figure;
colors = [0 0 1; 1 0 0; 0 1 0]; % colores distintos por condición
leg = gobjects(0);
legendHandles = gobjects(1, numel(subVars));
xaxis = xmid;
for k = 1:numel(subVars)
for i = 1:numel(cellFields{k})
yaxis = J_cell{k,i};
if k == 1
h = plot(xaxis, yaxis, 'Color', colors(k,:), 'LineWidth', 1, ...
'LineStyle', '--', 'Marker', 'square', 'DisplayName', subVars{k});
elseif k == 2
h = plot(xaxis, yaxis, 'Color', colors(k,:), 'LineWidth', 1, ...
'LineStyle', '--', 'Marker', '*', 'DisplayName', subVars{k});
else
h = plot(xaxis, yaxis, 'Color', colors(k,:), 'LineWidth', 1, ...
'LineStyle', '--', 'Marker', '*', 'DisplayName', subVars{k});
end
hold on;
if i == 1
legendHandles(k) = h;
else
set(h, 'HandleVisibility', 'off'); % no añadir entradas duplicadas
end
end
end
grid on;
hold off;
title('Probability flux');
xlabel('Anisotropy', 'FontSize', 14);
ylabel('value (A.U.)', 'FontSize', 14);
legend(legendHandles, 'Location', 'best');
end
%% ===================== EPR =============================
for f_dummy = 1:1 % Dummy for to collapse it
% Inicialización de estructuras para EPR
EPR_cell = cell(numel(subVars), size(x0,2)); % EPR por célula
EPR_cond = nan(numel(subVars), 1); % EPR promedio por condición
% Parámetro de regularización para evitar divisiones por cero
epsilon = 1e-12;
dx_bins = diff(edges);
for k = 1:numel(subVars)
EPR_temp = []; % almacena EPR de cada célula en esta condición
for i = 1:numel(cellFields{k})
if isempty(J_cell{k,i}) || isempty(D_cell{k,i}) || isempty(P{k,i})
continue;
end
% Tasa de producción de entropía (EPR): J² / (D·P)
EPR_bins = (J_cell{k,i}.^2) ./ (D_cell{k,i} .* (P{k,i} + epsilon));
% Integración numérica (suma de Riemann)
EPR_cell{k,i} = sum(EPR_bins .* dx_bins, 'omitnan');
EPR_temp = [EPR_temp; EPR_cell{k,i}];
end
% Promedio por condición
EPR_cond(k) = mean(EPR_temp, 'omitnan');
end
% Mostrar resultados por consola
fprintf('Resultados de Producción de Entropía (EPR):\n');
for k = 1:numel(subVars)
fprintf('Condición %s: %.4f\n', subVars{k}, EPR_cond(k));
end
% Gráfica comparativa de EPR por condición
figure;
bar(EPR_cond);
set(gca, 'XTickLabel', subVars);
ylabel('EPR Total (A.U.)');
title('Costo Termodinámico por Condición');
grid on;
end % end dummy for
%% ================== Flujo Promedio ===============================
Jcond = cell(numel(subVars), 1);
for k = 1:size(J_cell, 1)
Jmat = [];
for i = 1:size(J_cell, 2)
if ~isempty(J_cell{k,i})
Jmat = [Jmat; J_cell{k,i}];
end
end
Jcond{k} = mean(Jmat, 1, 'omitnan');
end
% --- Gráfica de flujo promedio ---
for f_dummy = 1:1 % Dummy for to collapse it
figure;
colors = [0 0 1; 1 0 0; 0 1 0];
leg = gobjects(0);
legendHandles = gobjects(1, numel(subVars));
xaxis = xmid;
for k = 1:numel(subVars)
yaxis = Jcond{k};
if k == 1
h = plot(xaxis, yaxis, 'Color', colors(k,:), 'LineWidth', 1, ...
'LineStyle', '--', 'Marker', 'square', 'DisplayName', subVars{k});
elseif k == 2
h = plot(xaxis, yaxis, 'Color', colors(k,:), 'LineWidth', 1, ...
'LineStyle', '--', 'Marker', '*', 'DisplayName', subVars{k});
else
h = plot(xaxis, yaxis, 'Color', colors(k,:), 'LineWidth', 1, ...
'LineStyle', '--', 'Marker', '*', 'DisplayName', subVars{k});
end
hold on;
legendHandles(k) = h;
set(h, 'HandleVisibility', 'off'); % no añadir entradas duplicadas
end
grid on;
hold off;
title('Probability flux average');
xlabel('Anisotropy', 'FontSize', 14);
ylabel('value (A.U.)', 'FontSize', 14);
legend(legendHandles, 'Location', 'best');
end
%% ============================== Flujo temporal =============================
N_frames = numel(data.Anisotropy.Living.cell1{:}.Frame); % Total de frames
WinSize = 4; % Frames por ventana
N_step = 2; % Frames de avance por iteración
N_Window = floor((N_frames - WinSize) / N_step) + 1; % Total de ventanas
% Variables para cada ventana
a_cell_w = cell(numel(subVars), size(x0,2), N_Window);
D_cell_w = cell(numel(subVars), size(x0,2), N_Window);
P_w = cell(numel(subVars), size(x0,2), N_Window);
J_cell_w = cell(numel(subVars), size(x0,2), N_Window);
for j_cond = 1:numel(subVars) % condición
for k = 1:numel(cellFields{j_cond}) % célula
% Serie completa de anisotropía de esta célula
anisotropy_all = celulas{1,j_cond}.(cellFields{j_cond}{k}){:}.Mean;
for w = 1:N_Window % ventana temporal
% Índices de la ventana (comprobado: correcto)
idx_start = (w-1)*N_step + 1;
idx_end = idx_start + WinSize - 1;
% Anisotropía en la ventana
anisotropy_win = anisotropy_all(idx_start:idx_end);
% Si anisotropy_win tiene WinSize puntos, dx tiene WinSize-1
dx_win = diff(anisotropy_win);
x0_win = anisotropy_win(1:end-1);
% Inicialización de deriva y difusión por ventana
a_local = nan(1, nBins);
D_local = nan(1, nBins);
% Probabilidad de la ventana con KDE (consistente con el resto)
[f_win, ~] = ksdensity(anisotropy_win, xmid);
P_local = max(f_win, 1e-8);
% Binado local
for b = 1:nBins
idx_bin = find(x0_win >= edges(b) & x0_win < edges(b+1));
if isempty(idx_bin) || numel(idx_bin) < 3
continue;
end
dx_bin = dx_win(idx_bin);
% Deriva local
a_local(b) = mean(dx_bin) / dt;
% Difusión local
D_local(b) = var(dx_bin, 1) / (2*dt);
end
% Interpolación de huecos NaN
a_local = fillmissing(a_local, 'linear', 'EndValues', 'nearest');
D_local = fillmissing(D_local, 'linear', 'EndValues', 'nearest');
D_local(D_local <= 0 | ~isfinite(D_local)) = eps;
% Guardar
a_cell_w{j_cond, k, w} = a_local;
D_cell_w{j_cond, k, w} = D_local;
P_w{j_cond, k, w} = P_local;
% Construcción del flujo temporal
DP_local = D_local .* P_local;
J_cell_w{j_cond, k, w} = a_local .* P_local - gradient(DP_local, xmid);
end
end
end
%% ============= Promedio del flujo temporal por condición ==========
nCond = numel(subVars);
J_mean_cond = cell(nCond, 1);
J_std_cond = cell(nCond, 1);
J_sem_cond = cell(nCond, 1);
for j_cond = 1:nCond
nCell = numel(cellFields{j_cond});
J_stack = nan(nCell, N_Window, nBins);
for k = 1:nCell
for w = 1:N_Window
if isempty(J_cell_w{j_cond, k, w})
continue;
end
J_stack(k, w, :) = J_cell_w{j_cond, k, w};
end
end
% Promedio sobre células manteniendo ventana temporal y bin
J_mean_cond{j_cond} = squeeze(mean(J_stack, 1, 'omitnan'));
J_std_cond{j_cond} = squeeze(std(J_stack, 0, 1, 'omitnan'));
J_sem_cond{j_cond} = J_std_cond{j_cond} ./ sqrt(sum(~isnan(J_stack(:,1,1)), 1));
end
%% =========== Plotting temporal flux =======================
% Centro temporal de cada ventana (tiempo real en frames)
time_w = nan(N_Window, 1);
for w = 1:N_Window
idx_start = (w-1)*N_step + 1;
time_w(w) = idx_start + (WinSize - 1) / 2;
end
% Gráfica de mapa de calor del flujo promedio por condición
for j_cond = 1:nCond
figure('Color', 'w');
imagesc(xmid, time_w, J_mean_cond{j_cond});
set(gca, 'YDir', 'normal'); % tiempo crece hacia arriba
colorbar;
xlabel('Anisotropía (x)');
ylabel('Tiempo (Frames)');
title(['Flujo temporal promedio: ' subVars{j_cond}]);
end
%% ============= EPR local en tiempo: epr(x,t) = J(x,t)² / (D(x,t)·P(x,t)) ===========
% EPR local por célula y ventana
EPRx_cell_w = cell(nCond, size(x0,2), N_Window);
for j_cond = 1:nCond
for k = 1:numel(cellFields{j_cond})
for w = 1:N_Window
if isempty(J_cell_w{j_cond,k,w}) || isempty(D_cell_w{j_cond,k,w}) || isempty(P_w{j_cond,k,w})
EPRx_cell_w{j_cond,k,w} = nan(1, nBins);
continue;
end
Jloc = J_cell_w{j_cond, k, w};
Dloc = D_cell_w{j_cond, k, w};
Ploc = P_w{j_cond, k, w};
denom = Dloc .* Ploc;
denom(~isfinite(denom) | denom <= 1e-12) = 1e-12;
EPRx_cell_w{j_cond,k,w} = (Jloc.^2) ./ denom;
end
end
end
%% ============== Promedio entre células por condición ==============
EPRx_mean_cond = cell(nCond, 1);
for j_cond = 1:nCond
nCell = numel(cellFields{j_cond});
EPR_stack = nan(nCell, N_Window, nBins);
for k = 1:nCell
for w = 1:N_Window
EPR_stack(k, w, :) = EPRx_cell_w{j_cond, k, w};
end
end
% Promedio sobre células
EPRx_mean_cond{j_cond} = squeeze(mean(EPR_stack, 1, 'omitnan'));
% tamaño: N_Window × nBins
end
% --- Gráfica de mapa de calor de EPR local promedio por condición ---
for j_cond = 1:nCond
figure('Color', 'w');
imagesc(xmid, time_w, EPRx_mean_cond{j_cond});
set(gca, 'YDir', 'normal');
colorbar;
xlabel('Anisotropy');
ylabel('Time (frames)');
title(['Local EPR heatmap - ' subVars{j_cond}]);
colormap(turbo);
end
%% ======= EPR total por ventana a partir del mapa local =======
dx_bin_size = mean(diff(xmid));
EPR_total_cond = cell(nCond, 1);
for j_cond = 1:nCond
EPR_total_cond{j_cond} = sum(EPRx_mean_cond{j_cond}, 2, 'omitnan') * dx_bin_size;
end
% --- Gráfica de EPR total vs tiempo ---
figure('Color', 'w');
hold on;
for j_cond = 1:nCond
plot(time_w, EPR_total_cond{j_cond}, 'LineWidth', 2, 'DisplayName', subVars{j_cond});
end
xlabel('Time (frames)');
ylabel('Total EPR');
title('Temporal entropy production rate');
legend('Location', 'best');
grid on;
hold off;
    
end