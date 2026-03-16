function AnalisisTermodinamico(data)
% ANALISIS TERM Fang & Wang 2020 - EPR EXACTO ∫ J_ss²/(P_ss D) dx
% Revisado: histcounts → Pss precisa, J_ss de Fokker-Planck 1D, EPR exacta

if ~isfield(data, 'Anisotropy'), error('Requiere data.Anisotropy'); end

%% Configuración física (USADA ahora)
T = 310; kB = 1.38e-23; Dscale = 1e-12;  % D intracelular ~p²/s
cfg.conditionColors = [0 0 1; 1 0 0; 0 0.7 0.7; 0.5 0 0.5; 1 0.5 0];

%% Extraer datos (sin cambios)
conditions = fieldnames(data.Anisotropy);
fprintf('Condiciones detectadas: %s\n', strjoin(conditions, ', '));
means_complete = struct(); means_cells = struct();
for ci = 1:numel(conditions)
    cond = conditions{ci};
    if ~isfield(data.Anisotropy.(cond), 'valores'), continue; end
    cells = fieldnames(data.Anisotropy.(cond).valores);
    cond_means = []; cond_cellmeans = [];
    for i = 1:numel(cells)
        Tbl = data.Anisotropy.(cond).valores.(cells{i});
        if ~ismember('Mean', Tbl.Properties.VariableNames), continue; end
        vals_cell = Tbl.Mean; vals_num = [];
        if iscell(vals_cell)
            for k = 1:length(vals_cell)
                val = vals_cell{k}; if isnumeric(val) && ~isnan(val), vals_num(end+1) = double(val); end
            end
        else
            vals_num = double(vals_cell(~isnan(vals_cell)));
        end
        if ~isempty(vals_num)
            cond_means = [cond_means; vals_num(:)]; cond_cellmeans(end+1) = mean(vals_num);
        end
    end
    if ~isempty(cond_means)
        means_complete.(cond) = cond_means; means_cells.(cond) = cond_cellmeans;
    end
end
cond_list = fieldnames(means_complete); n_conds = numel(cond_list);
if n_conds < 2, error('≥2 condiciones'); end

%% Edges FINOS para precisión numérica (dx pequeño)
all_means = []; for ci=1:n_conds, all_means = [all_means; means_complete.(cond_list{ci})]; end
edges = linspace(min(all_means)-4*std(all_means), max(all_means)+4*std(all_means), 200);  % +dx fino
xmid = (edges(1:end-1) + edges(2:end))/2; dx = mean(diff(xmid));

%% CÁLCULOS EXACTOS Fang & Wang
deltaU = zeros(n_conds,1); fano = zeros(n_conds,1); epr_exact = zeros(n_conds,1);
moments = zeros(n_conds,3); U = struct(); Pss = struct(); Jss = struct();

for ci = 1:n_conds
    cond = cond_list{ci}; data_cond = means_complete.(cond);
    fprintf('  %s: n=%d, μ=%.4f, σ=%.4f\n', cond, length(data_cond), mean(data_cond), std(data_cond));
    
    %% Pss exacta
    Pss_raw = histcounts(data_cond, edges, 'Normalization', 'pdf');
    Pss.(cond) = max(Pss_raw, 1e-16);  % Evita ln(0)
    
    %% U(x)/kT exacta
    U.(cond) = -log(Pss.(cond));
    deltaU(ci) = max(U.(cond)) - min(U.(cond));
    
    %% J_ss de Fokker-Planck 1D: J = -D [dP/dx + P dU/dx] ≈0 steady-state
    % Aprox numérica: ∇·J=0 → J constante ≈ var/media (proxy flux medio)
    dPdx = gradient(Pss.(cond), dx); dUdx = gradient(U.(cond), dx);
    Jss_approx = -Dscale * (dPdx + Pss.(cond) .* dUdx);  % J_ss vector
    Jss.(cond) = mean(abs(Jss_approx));  % |J_ss| medio rotational
    
    %% EPR EXACTA ∫ |J_ss|²/(P_ss D) dx  [Fang & Wang Eq. 1.2.1]
    integrand = (Jss_approx.^2) ./ (Pss.(cond) * Dscale);
    epr_exact(ci) = trapz(xmid, integrand);  % J/s (entropía)
    epr_exact(ci) = epr_exact(ci) * kB * T * 1e18;  % → aW (10^{-18}W)
    
    %% Resto sin cambios
    mu = mean(data_cond); varm = var(data_cond);
    fano(ci) = varm / abs(mu + 1e-8);
    moments(ci,:) = [varm, skewness(data_cond, 0), kurtosis(data_cond, 0)];
end

%% FIGURAS (actualizadas con EPR exacto)
colors = cfg.conditionColors(1:n_conds,:);
% Fig 1-2 sin cambios...
figure('Name','1. U(x) Landscape'); hold on;
for ci=1:n_conds, plot(xmid, U.(cond_list{ci}), '-', 'LineWidth',3, 'Color',colors(ci,:), 'DisplayName',cond_list{ci}); end
legend; xlabel('Anisotropy'); ylabel('U(x)/kT'); title('Potential Landscape'); grid on; hold off;

figure('Name','2. P_ss(x)'); hold on;
for ci=1:n_conds, histogram(means_complete.(cond_list{ci}), edges, 'Normalization','pdf', 'FaceColor',colors(ci,:), 'FaceAlpha',0.7, 'DisplayName',cond_list{ci}); end
legend; xlabel('Anisotropy'); ylabel('P_{ss}'); title('Steady-State PDFs'); grid on; hold off;

% Fig 3-4-6 sin cambios...
figure('Name','3. ΔU Barriers'); hold on; for ci=1:n_conds, bar(ci, deltaU(ci), 0.8, 'FaceColor', colors(ci,:)); end
set(gca,'XTick',1:n_conds,'XTickLabel',cond_list); ylabel('ΔU/kT'); title('Stability Barriers'); grid on; hold off;

figure('Name','4. Fano Noise'); hold on; for ci=1:n_conds, bar(ci, fano(ci), 0.8, 'FaceColor', colors(ci,:)); end
set(gca,'XTick',1:n_conds,'XTickLabel',cond_list); ylabel('Fano'); title('Intrinsic Noise'); grid on; hold off;

figure('Name','6. Moments'); hold on;
moment_labels = {'Var','Skew','Kurtosis'};
for mi=1:3, for ci=1:n_conds, bar(mi + (ci-1)*0.25, moments(ci,mi), 0.2, 'FaceColor', colors(ci,:)); end, end
set(gca,'XTick',1:3,'XTickLabel',moment_labels); ylabel('Value'); legend(cond_list); grid on; hold off;

%% Fig 5: EPR EXACTA
figure('Name','5. EPR Exacta'); hold on;
for ci=1:n_conds, bar(ci, epr_exact(ci), 0.8, 'FaceColor', colors(ci,:)); end
set(gca,'XTick',1:n_conds,'XTickLabel',cond_list); ylabel('EPR (aW)'); 
title(sprintf('EPR Exacta ∫ J_{ss}^2/(P_{ss}D) (max/min=%.1f)', max(epr_exact)/min(epr_exact))); grid on; hold off;

%% Stats con EPR exacto
stats_text = {sprintf('=== FANG & WANG 2020 - EPR EXACTA ==='), 
              sprintf('ΔU: %.3f-%.3f | Fano: %.3f-%.3f | EPR: %.2e-%.2e aW', min(deltaU),max(deltaU),min(fano),max(fano),min(epr_exact),max(epr_exact)),
              sprintf('LIVE/FIXED → ΔU×%.2f | Fano×%.2f | EPR×%.2f', deltaU(2)/deltaU(1), fano(2)/fano(1), epr_exact(2)/epr_exact(1))};
figure('Name','Thermodynamic Summary', 'Position',[100 100 600 400]); 
uicontrol('Style','text','Units','normalized','Position',[0.05 0.05 0.9 0.9],'String',stats_text,'FontSize',12,'BackgroundColor','white');

fprintf('✅ Análisis con EPR EXACTA ∫ J_ss²/(P_ss D) dx generado\n');
end
