function Termo (data)
%LA DIFERENCIA CON ANALISIS TERMODINAMICO ES QUE PARA LA SECCION "DYNAMICS"
% AQUI SE CONSIDERA UN BIN (Y EDGES) ESPECIFICO POR CONDICION, NO TODO EN
% UNO, ES DECIR, QUE EN LOS CALCULOS DE PROBABILIDAD (P), FLUJO (J),
% DIFUSION (D), ETC, ASI COMO LAS GRAFICAS, CADA CONDICION TIENE SU EJE X
% EN LUGAR DE TENER UN SOLO EJE PARA TODAS LAS CONDICIONES. 


K_b = 1.380649e-23; % Constante de Boltzman
dt = 5; % segs
topFields = fieldnames(data); % {'Anisotropy','MSD'}
for f=1:1 %dummy for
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
end
%% =========================== Dynamics ===================================
for f=1:1
sub     = data.Anisotropy; % we work only with anisitropy
subVars = sub.Properties.VariableNames; % Fixed, Living, FCCP

celulas    = cell(1, numel(subVars));
cellFields = cell(1, numel(subVars));
for k = 1:numel(subVars)
    celulas{1,k}  = sub.(subVars{k});
    flds          = fieldnames(celulas{1,k});
    cellFields{k} = flds(startsWith(flds, 'cell'));
end

% --- Paso 1: acumular datos por condición ---
all_means_k = cell(1, numel(subVars));
for k = 1:numel(subVars)
    all_means_k{k} = [];
    for i = 1:numel(cellFields{k})
        vals            = celulas{1,k}.(cellFields{k}{i}){:}.Mean;
        all_means_k{k}  = [all_means_k{k}; vals(:)];
    end
end

% --- Paso 2: edges y grid KDE propios por condición ---
nBins      = 15;%Automatizar esto
edges_cond = struct();
xmid_cond  = struct();
for k = 1:numel(subVars)
    x_lo_k                  = quantile(all_means_k{k}, 0.05);
    x_hi_k                  = quantile(all_means_k{k}, 0.95);
    edges_cond.(subVars{k}) = linspace(x_lo_k, x_hi_k, nBins+1); % para bins
    xmid_cond.(subVars{k})  = linspace(x_lo_k, x_hi_k, 200);     % para KDE
end

% --- Paso 3: vals, dx, x0 ---
vals = {};  dx = {};  x0 = {};
for k = 1:numel(subVars)
    for i = 1:numel(cellFields{k})
        vals{k,i} = celulas{1,k}.(cellFields{k}{i}){:}.Mean;
        dx{k,i}   = vals{k,i}(2:end) - vals{k,i}(1:end-1);
        x0{k,i}   = vals{k,i}(1:end-1);
    end
end
% Recorre los bins definidos por 'edges' y obtiene para cada bin los índices
% de los valores en x0 que caen dentro del intervalo [edges(b), edges(b+1))
% Resultado: idxBins{b}{k,i} es un cell array por bin; dentro hay una cell
% por cada par (k,i) con los índices relativos a x0{k,i}.
idxBins = cell(numel(subVars), 1); % ahora indexado por condición k
for k = 1:numel(subVars)
    edges_k  = edges_cond.(subVars{k});
    nBins_k  = numel(edges_k) - 1;
    bins_k   = cell(nBins_k, 1);

    for b = 1:nBins_k
        eL = edges_k(b);
        eR = edges_k(b+1);
        idxPerCondition = cell(1, numel(cellFields{k}));
        for i = 1:numel(cellFields{k})
            xi = x0{k,i};
            if isempty(xi)
                idxPerCondition{i} = [];
                continue;
            end
            if b < nBins_k
                idxPerCondition{i} = find(xi >= eL & xi < eR);
            else
                idxPerCondition{i} = find(xi >= eL & xi <= eR);
            end
        end
        bins_k{b} = idxPerCondition;
    end
    idxBins{k} = bins_k;
end
end
%% =================== Deriva y difusión =========================
for f=1:1
% Esto funciona igual que Analisis termodinamico, a ecepcion que tiene
% un "edge" por condicion en lugar de uno general. 
a_cell = cell(numel(subVars), size(x0,2)); % a_cell{k,i}(b)
D_cell = cell(numel(subVars), size(x0,2)); % D_cell{k,i}(b)
for k = 1:numel(subVars)
    edges_k = edges_cond.(subVars{k});
    nBins_k = numel(edges_k) - 1;

    for i = 1:numel(cellFields{k})
        a_cell{k,i} = nan(1, nBins_k);
        D_cell{k,i} = nan(1, nBins_k);

        for b = 1:nBins_k
            idx    = idxBins{k}{b}{i};
            if isempty(idx) || numel(idx) < 5, continue; end %revisar
            dx_bin = dx{k,i}(idx);
            a_cell{k,i}(b) = mean(dx_bin) / dt;
            D_cell{k,i}(b) = var(dx_bin, 1) / (2*dt);
        end

        a_cell{k,i} = fillmissing(a_cell{k,i}, 'linear', 'EndValues', 'nearest');
        D_cell{k,i} = fillmissing(D_cell{k,i}, 'linear', 'EndValues', 'nearest');
        D_cell{k,i}(D_cell{k,i} <= 0 | ~isfinite(D_cell{k,i})) = eps;
    end
    end
end 
%% ============================= Flujo ================================
% Probabilidad por célula con KDE (consistente con U(x))
% Se evalúa sobre xmid_k (centros de bins propios de cada condición)
% para garantizar que P, a_cell y D_cell tengan la misma longitud.

for f=1:1
P      = cell(numel(subVars), size(x0,2));
J_cell = cell(numel(subVars), size(x0,2));

for k = 1:numel(subVars)
    % Grid propio: centros de los bins de esta condición (longitud nBins_k)
    edges_k = edges_cond.(subVars{k});
    xmid_k  = 0.5*(edges_k(1:end-1) + edges_k(2:end)); % 1 × nBins_k

    for i = 1:numel(cellFields{k})
        anisotropy = celulas{1,k}.(cellFields{k}{i}){:}.Mean;

        % KDE evaluado en los centros de bin → misma longitud que a_cell y D_cell
        [f_k, ~] = ksdensity(anisotropy, xmid_k);
        P{k,i}   = max(f_k, 1e-8);

        % Flujo de probabilidad: J = a·P - ∂x(D·P)  (Fokker-Planck)
        DP          = D_cell{k,i} .* P{k,i};
        J_cell{k,i} = a_cell{k,i} .* P{k,i} - gradient(DP, xmid_k);
    end
end
end
% --- Gráfica de flujo: media ± SEM por condición ---
%Basicamente esto seria a lo que corresponderia el flujo promedio
%en "Analisis termodinamico".

for f_dummy = 1:1 % Dummy for to collapse it
    figure;
    colors        = [0 0 1; 1 0 0; 0 1 0];
    legendHandles = gobjects(1, numel(subVars));

    for k = 1:numel(subVars)
        % Grid propio de esta condición
        edges_k = edges_cond.(subVars{k});
        xmid_k  = 0.5*(edges_k(1:end-1) + edges_k(2:end)); % 1 × nBins_k

        % Apilar J de todas las células (filas = células)
        Jmat = [];
        for i = 1:numel(cellFields{k})
            if ~isempty(J_cell{k,i})
                Jmat = [Jmat; J_cell{k,i}];
            end
        end
        if isempty(Jmat), continue; end

        J_mean = mean(Jmat, 1, 'omitnan'); %Mean per cell.
        J_sem  = std(Jmat, 0, 1, 'omitnan') / sqrt(size(Jmat, 1));

        % Banda de error SEM como área sombreada
        % fill([xmid_k, fliplr(xmid_k)], ...
        %      [J_mean + J_sem, fliplr(J_mean - J_sem)], ...
        %      colors(k,:), 'FaceAlpha', 0.15, 'EdgeColor', 'none', ...
        %      'HandleVisibility', 'off');
        hold on;

        % Línea de la media
        h = plot(xmid_k, J_mean, 'Color', colors(k,:), 'LineWidth', 2, ...
                 'DisplayName', subVars{k});
        legendHandles(k) = h;
    end

    grid on;
    hold off;
    title('Probability flux (mean ± SEM)');
    xlabel('Anisotropy', 'FontSize', 14);
    ylabel('value (A.U.)', 'FontSize', 14);
    legend(legendHandles, 'Location', 'best');
end
%% ===================== EPR =============================
for f_dummy = 1:1 % Dummy for to collapse it

    % Inicialización de estructuras para EPR
    EPR_cell = cell(numel(subVars), size(x0,2)); % EPR por célula
    EPR_cond = nan(numel(subVars), 1);           % EPR promedio por condición

    for k = 1:numel(subVars)
        % dx_bins propio de esta condición (mejora 1: grids separados)
        edges_k = edges_cond.(subVars{k});
        dx_bins = diff(edges_k); % 1 × nBins_k

        EPR_temp = []; % almacena EPR de cada célula en esta condición
        for i = 1:numel(cellFields{k})
            if isempty(J_cell{k,i}) || isempty(D_cell{k,i}) || isempty(P{k,i})
                continue;
            end

            % Tasa de producción de entropía: J² / (D·P)
            % Se protege el producto conjunto D·P (no solo P)
            denom    = D_cell{k,i} .* P{k,i};
            denom(denom < 1e-12) = 1e-12; 
            %This is a vector with same length of bins
            EPR_bins = (J_cell{k,i}.^2) ./ denom; 

            % Integración numérica (suma de Riemann over all bins)
            EPR_cell{k,i} = sum(EPR_bins .* dx_bins, 'omitnan');
            %Vector con todos los valores para una condicion.
            EPR_temp       = [EPR_temp; EPR_cell{k,i}];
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

% %% ================== Flujo Promedio ===============================
% Jcond = cell(numel(subVars), 1);
% for k = 1:size(J_cell, 1)
% Jmat = [];
% for i = 1:size(J_cell, 2)
% if ~isempty(J_cell{k,i})
% Jmat = [Jmat; J_cell{k,i}];
% end
% end
% Jcond{k} = mean(Jmat, 1, 'omitnan');
% end
% % --- Gráfica de flujo promedio ---
% for f_dummy = 1:1 % Dummy for to collapse it
% figure;
% colors = [0 0 1; 1 0 0; 0 1 0];
% leg = gobjects(0);
% legendHandles = gobjects(1, numel(subVars));
% xaxis = xmid;
% for k = 1:numel(subVars)
% yaxis = Jcond{k};
% if k == 1
% h = plot(xaxis, yaxis, 'Color', colors(k,:), 'LineWidth', 1, ...
% 'LineStyle', '--', 'Marker', 'square', 'DisplayName', subVars{k});
% elseif k == 2
% h = plot(xaxis, yaxis, 'Color', colors(k,:), 'LineWidth', 1, ...
% 'LineStyle', '--', 'Marker', '*', 'DisplayName', subVars{k});
% else
% h = plot(xaxis, yaxis, 'Color', colors(k,:), 'LineWidth', 1, ...
% 'LineStyle', '--', 'Marker', '*', 'DisplayName', subVars{k});
% end
% hold on;
% legendHandles(k) = h;
% set(h, 'HandleVisibility', 'off'); % no añadir entradas duplicadas
% end
% grid on;
% hold off;
% title('Probability flux average');
% xlabel('Anisotropy', 'FontSize', 14);
% ylabel('value (A.U.)', 'FontSize', 14);
% legend(legendHandles, 'Location', 'best');
% end
%% ============================== Flujo temporal =============================
for f=1:1
N_frames = numel(data.Anisotropy.Living.cell1{:}.Frame); % Total de frames
WinSize  = 12;  % Frames por ventana, Buscar automatizar
N_step   = 2;  % Frames de avance por iteración. Buscar automatizar. 
N_Window = floor((N_frames - WinSize) / N_step) + 1; % Total de ventanas
edges_cond_w = struct();
xmid_cond_w  = struct();
nBins_w=3; %Buscar Automatizar. 
for k = 1:numel(subVars)
    x_lo_k                   = quantile(all_means_k{k}, 0.05);
    x_hi_k                   = quantile(all_means_k{k}, 0.95);
    edges_cond_w.(subVars{k}) = linspace(x_lo_k, x_hi_k, nBins_w+1); % 5 bins
    xmid_cond_w.(subVars{k})  = 0.5*(edges_cond_w.(subVars{k})(1:end-1) + ...
                                      edges_cond_w.(subVars{k})(2:end));
end
% Variables para cada ventana
a_cell_w = cell(numel(subVars), size(x0,2), N_Window);
D_cell_w = cell(numel(subVars), size(x0,2), N_Window);
P_w      = cell(numel(subVars), size(x0,2), N_Window);
J_cell_w = cell(numel(subVars), size(x0,2), N_Window);

for j_cond = 1:numel(subVars)   % condición

    % Grid propio de esta condición para ventanas (nBins_w bins)
    edges_k = edges_cond_w.(subVars{j_cond});
    xmid_k  = xmid_cond_w.(subVars{j_cond}); % 1 × nBins_w
    nBins_k = numel(xmid_k);

    for k = 1:numel(cellFields{j_cond})   % célula

        % Serie completa de anisotropía de esta célula
        anisotropy_all = celulas{1,j_cond}.(cellFields{j_cond}{k}){:}.Mean;

        for w = 1:N_Window   % ventana temporal

            % Índices de la ventana (comprobado: correcto)
            idx_start      = (w-1)*N_step + 1;
            idx_end        = idx_start + WinSize - 1;

            % Anisotropía en la ventana
            anisotropy_win = anisotropy_all(idx_start:idx_end);

            % Si anisotropy_win tiene WinSize puntos, dx tiene WinSize-1
            dx_win = diff(anisotropy_win);
            x0_win = anisotropy_win(1:end-1);

            % Inicialización de deriva y difusión por ventana (nBins_k bins)
            a_local = nan(1, nBins_k);
            D_local = nan(1, nBins_k);

            % Probabilidad de la ventana con KDE sobre grid propio
            [f_win, ~] = ksdensity(anisotropy_win, xmid_k);
            P_local    = max(f_win, 1e-8);

            % Binado local con edges propios de la condición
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
                D_local(b) = var(dx_bin_w, 1) / (2*dt);
            end

            % Interpolación de huecos NaN
            a_local = fillmissing(a_local, 'linear', 'EndValues', 'nearest');
            D_local = fillmissing(D_local, 'linear', 'EndValues', 'nearest');
            D_local(D_local <= 0 | ~isfinite(D_local)) = eps;

            % Guardar
            a_cell_w{j_cond, k, w} = a_local;
            D_cell_w{j_cond, k, w} = D_local;
            P_w{j_cond, k, w}      = P_local;

            % Flujo temporal: J = a·P - ∂x(D·P)  con grid propio
            DP_local               = D_local .* P_local;
            J_cell_w{j_cond, k, w} = a_local .* P_local - gradient(DP_local, xmid_k);
        end
    end
end
end
%% ============= Promedio del flujo temporal por condición ==========
%Last step we got temporal flux per condition, per cell. Now in here
% we obtain the mean over cells so we end up with temporal flux per 
% condition.
for f=1:1
nCond       = numel(subVars);
J_mean_cond = cell(nCond, 1);
J_std_cond  = cell(nCond, 1);
J_sem_cond  = cell(nCond, 1);

for j_cond = 1:nCond
    nCell   = numel(cellFields{j_cond});

    % nBins_k propio de esta condición
    nBins_k = numel(xmid_cond_w.(subVars{j_cond}));
    J_stack = nan(nCell, N_Window, nBins_k);

    for k = 1:nCell
        for w = 1:N_Window
            if isempty(J_cell_w{j_cond, k, w})
                continue;
            end
            %Reducimos la dimension de condicion.
            J_stack(k, w, :) = J_cell_w{j_cond, k, w}; 
        end
    end

    % Promedio sobre células manteniendo ventana temporal y bin
    J_mean_cond{j_cond} = squeeze(mean(J_stack, 1, 'omitnan'));
    J_std_cond{j_cond}  = squeeze(std(J_stack,  0, 1, 'omitnan'));
    J_sem_cond{j_cond}  = J_std_cond{j_cond} ./ sqrt(sum(~isnan(J_stack(:,1,1)), 1));
end
end

%% =========== Plotting temporal flux =======================
% Centro temporal de cada ventana (tiempo real en frames)
for f=1:1
time_w = nan(N_Window, 1);
for w = 1:N_Window
    idx_start = (w-1)*N_step + 1;
    time_w(w) = idx_start + (WinSize - 1) / 2;
end

% Gráfica de mapa de calor del flujo promedio por condición
for j_cond = 1:nCond
    figure('Color', 'w');
    imagesc(xmid_cond_w.(subVars{j_cond}), time_w, J_mean_cond{j_cond});
    set(gca, 'YDir', 'normal'); % tiempo crece hacia arriba
    colorbar;
    xlabel('Anisotropía (x)');
    ylabel('Tiempo (Frames)');
    title(['Flujo temporal promedio: ' subVars{j_cond}]);
end
end
%% ============= EPR local en tiempo ===========
for f=1:1
EPRx_cell_w = cell(nCond, size(x0,2), N_Window);

for j_cond = 1:nCond
    nBins_k = numel(xmid_cond_w.(subVars{j_cond})); % propio de la condición

    for k = 1:numel(cellFields{j_cond})
        for w = 1:N_Window

            if isempty(J_cell_w{j_cond,k,w}) || ...
               isempty(D_cell_w{j_cond,k,w}) || ...
               isempty(P_w{j_cond,k,w})
                EPRx_cell_w{j_cond,k,w} = nan(1, nBins_k);
                continue;
            end

            Jloc  = J_cell_w{j_cond, k, w};
            Dloc  = D_cell_w{j_cond, k, w};
            Ploc  = P_w{j_cond, k, w};

            % Proteger producto conjunto D·P
            denom = Dloc .* Ploc;
            denom(~isfinite(denom) | denom <= 1e-12) = 1e-12;

            EPRx_cell_w{j_cond,k,w} = (Jloc.^2) ./ denom;
        end
    end
end
end
%% ============== Promedio entre células por condición ==============
for f=1:1
EPRx_mean_cond = cell(nCond, 1);

for j_cond = 1:nCond
    nCell   = numel(cellFields{j_cond});
    nBins_k = numel(xmid_cond_w.(subVars{j_cond})); % propio de la condición

    EPR_stack = nan(nCell, N_Window, nBins_k);

    for k = 1:nCell
        for w = 1:N_Window
            %reducimos una dimesion (de condicion)
            EPR_stack(k, w, :) = EPRx_cell_w{j_cond, k, w};
        end
    end

    % Promedio sobre células → tamaño: N_Window × nBins_k
    EPRx_mean_cond{j_cond} = squeeze(mean(EPR_stack, 1, 'omitnan'));
end
end
% --- Gráfica de mapa de calor de EPR local promedio por condición ---
for j_cond = 1:nCond
    figure('Color', 'w');
    imagesc(xmid_cond_w.(subVars{j_cond}), time_w, EPRx_mean_cond{j_cond});
    set(gca, 'YDir', 'normal');
    colorbar;
    xlabel('Anisotropy');
    ylabel('Time (frames)');
    title(['Local EPR heatmap - ' subVars{j_cond}]);
    colormap(turbo);
end
%% ======= EPR total por ventana a partir del mapa local =======
for f=1:1
EPR_total_cond = cell(nCond, 1);

for j_cond = 1:nCond
    % dx propio de la condición (grids pueden tener distinto espaciado)
    dx_bin_size               = mean(diff(xmid_cond_w.(subVars{j_cond})));
    %EPRx_mean_cond es un vector (N_windows x Nbins). Al sumar en la
    %dimension de las columnas, colapsamos los bins y nos da un vector de
    %dimension N_windows. 
    EPR_total_cond{j_cond}    = sum(EPRx_mean_cond{j_cond}, 2, 'omitnan') * dx_bin_size;
end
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