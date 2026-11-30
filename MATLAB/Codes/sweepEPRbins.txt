function results = sweepEPRbins(data, nBinsList, nBoot, useSurrogates, nSurr, dt)
% Barrido de nBins sobre el EPR total 1D por celula (serie completa).
% data: estructura con data.Anisotropy.Fixed (tabla 1xN de tablas 1200x10)
%       y data.Anisotropy.Living (igual).
% nBinsList: vector de numeros de bins a probar
% nBoot: numero de replicates bootstrap para el IC del cociente
% useSurrogates: true para anadir suelo IAAFT
% nSurr: numero de sustitutos IAAFT por celula (default 10)
% dt: paso temporal en segundos (default 0.070)

if nargin < 2, nBinsList = [5 10 15 20 30 50 100]; end
if nargin < 3, nBoot = 1000; end
if nargin < 4, useSurrogates = false; end
if nargin < 5, nSurr = 10; end
if nargin < 6, dt = 0.090; end

conds = {'Fixed','Living'};
nC = numel(conds);
nB = numel(nBinsList);

% --- Calcular la rejilla comun una sola vez ---
allMeans = [];
for c = 1:nC
    T = data.Anisotropy.(conds{c});
    cells = T.Properties.VariableNames;
    for k = 1:numel(cells)
        y = T.(cells{k}){:}.Mean;
        allMeans = [allMeans; y(:)];
    end
end
xLo = quantile(allMeans, 0.05);
xHi = quantile(allMeans, 0.95);

EPR = nan(nB, nC);
EPRq1 = nan(nB, nC); EPRq3 = nan(nB, nC);
ratioMed = nan(nB,1); ratioLo = nan(nB,1); ratioHi = nan(nB,1);
surrogateMed = nan(nB, nC);

for ib = 1:nB
    nBins = nBinsList(ib);
    edges = linspace(xLo, xHi, nBins + 1);
    xmid = 0.5 * (edges(1:end-1) + edges(2:end));
    dxBins = diff(edges);

    eprCell = cell(1, nC);
    for c = 1:nC
        T = data.Anisotropy.(conds{c});
        cells = T.Properties.VariableNames;
        eprCell{c} = nan(numel(cells), 1);

        for k = 1:numel(cells)
            y = T.(cells{k}){:}.Mean;
            y = y(:);

            % --- Incrementos ---
            dx = diff(y);
            x0 = y(1:end-1);

            % --- Deriva y difusion por bin ---
            a = nan(1, nBins); D = nan(1, nBins);
            for b = 1:nBins
                if b < nBins
                    idx = find(x0 >= edges(b) & x0 < edges(b+1));
                else
                    idx = find(x0 >= edges(b) & x0 <= edges(b+1));
                end
                if isempty(idx) || numel(idx) < 5, continue; end
                dxBin = dx(idx);
                a(b) = mean(dxBin) / dt;
                D(b) = var(dxBin, 1) / (2 * dt);
            end
            a = fillmissing(a, 'linear', 'EndValues', 'nearest');
            D = fillmissing(D, 'linear', 'EndValues', 'nearest');
            D(D <= 0 | ~isfinite(D)) = eps;

            % --- KDE de P sobre los centros de bin ---
            [f, ~] = ksdensity(y, xmid);
            P = max(f, 1e-8);

            % --- Flujo J = a*P - d/dx(D*P) ---
            DP = D .* P;
            J = a .* P - gradient(DP, xmid);

            % --- EPR total por celula ---
            denom = D .* P;
            denom(denom < 1e-12) = 1e-12;
            eprCell{c}(k) = sum((J.^2 ./ denom) .* dxBins, 'omitnan');
        end

        EPR(ib,c) = median(eprCell{c}, 'omitnan');
        EPRq1(ib,c) = quantile(eprCell{c}, 0.25);
        EPRq3(ib,c) = quantile(eprCell{c}, 0.75);
    end

    % --- Bootstrap del cociente ---
    [ratioMed(ib), ratioLo(ib), ratioHi(ib)] = ...
        bootstrap_ratio(eprCell{1}, eprCell{2}, nBoot);

    % --- Sustitutos IAAFT ---
    if useSurrogates
        for c = 1:nC
            T = data.Anisotropy.(conds{c});
            cells = T.Properties.VariableNames;
            surrEPR = nan(nSurr, 1);
            for s = 1:nSurr
                eprS = nan(numel(cells), 1);
                for k = 1:numel(cells)
                    y = T.(cells{k}){:}.Mean;
                    y = y(:);
                    ySurr = iaaft_surrogate(y);

                    % Repetir el calculo de EPR con la serie sustituta
                    dx = diff(ySurr); x0 = ySurr(1:end-1);
                    a = nan(1, nBins); D = nan(1, nBins);
                    for b = 1:nBins
                        if b < nBins
                            idx = find(x0 >= edges(b) & x0 < edges(b+1));
                        else
                            idx = find(x0 >= edges(b) & x0 <= edges(b+1));
                        end
                        if isempty(idx) || numel(idx) < 5, continue; end
                        dxBin = dx(idx);
                        a(b) = mean(dxBin) / dt;
                        D(b) = var(dxBin, 1) / (2 * dt);
                    end
                    a = fillmissing(a, 'linear', 'EndValues', 'nearest');
                    D = fillmissing(D, 'linear', 'EndValues', 'nearest');
                    D(D <= 0 | ~isfinite(D)) = eps;
                    [f, ~] = ksdensity(ySurr, xmid);
                    P = max(f, 1e-8);
                    DP = D .* P;
                    J = a .* P - gradient(DP, xmid);
                    denom = D .* P;
                    denom(denom < 1e-12) = 1e-12;
                    eprS(k) = sum((J.^2 ./ denom) .* dxBins, 'omitnan');
                end
                surrEPR(s) = median(eprS, 'omitnan');
            end
            surrogateMed(ib,c) = median(surrEPR);
        end
    end
end

% --- Graficas ---
figure('Name','EPR vs nBins');
errorbar(nBinsList, EPR(:,1), EPR(:,1)-EPRq1(:,1), EPRq3(:,1)-EPR(:,1), 'o-', 'DisplayName','Fixed');
hold on;
errorbar(nBinsList, EPR(:,2), EPR(:,2)-EPRq1(:,2), EPRq3(:,2)-EPR(:,2), 's-', 'DisplayName','Living');
if useSurrogates
    plot(nBinsList, surrogateMed(:,1), 'o--', 'Color',[0.5 0.5 0.5], 'DisplayName','IAAFT Fixed');
    plot(nBinsList, surrogateMed(:,2), 's--', 'Color',[0.5 0.5 0.5], 'DisplayName','IAAFT Living');
end
set(gca,'XScale','log'); legend; grid on;
set(gca,'YScale','log')
xlabel('nBins'); ylabel('EPR total por celula (mediana, IQR)');

figure('Name','Cociente Living/Fixed vs nBins');
errorbar(nBinsList, ratioMed, ratioMed-ratioLo, ratioHi-ratioMed, 'o-');
yline(1,'k--','Cociente = 1');
set(gca,'XScale','log'); grid on;
set(gca,'YScale','log')
xlabel('nBins'); ylabel('Cociente Living/Fixed (mediana, IC95)');

results = struct('nBinsList',nBinsList, 'EPR',EPR, 'EPRq1',EPRq1, 'EPRq3',EPRq3, ...
    'ratioMed',ratioMed, 'ratioLo',ratioLo, 'ratioHi',ratioHi, ...
    'surrogateMed',surrogateMed);
end