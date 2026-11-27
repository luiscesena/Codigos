function res = termo_testEPR(data, nBins, nBoot, doNull)
% TERMO_TESTEPR
% Compara dos estimaciones globales de EPR:
%
% A: a, D y P por celula; despues promedia el EPR entre celulas.
% B: a, D y P agrupados por condicion; un EPR por condicion.
%
% Uso:
%   r = termo_testEPR(data, 10, 20);
%   r = termo_testEPR(data, 10, 200);
%   r = termo_testEPR(data, 10, 200, true);
%
% Requiere las funciones originales:
%   termo_readConditions
%   termo_extractIncrements
%   termo_binTrajectories
%   termo_computeDriftDiffusion
%   termo_computeFlux
%   termo_computeEPR
%
% IMPORTANTE:
% La funcion auxiliar eprPooledCond esta incluida al final.
% No pegues una segunda copia de termo_testEPR en este archivo.
%
% Esta es una herramienta de diagnostico. No valida por si misma
% la interpretacion termodinamica de los valores obtenidos.

%% 0) PARAMETROS MODIFICABLES

if nargin < 2 || isempty(nBins)
    nBins = 10;
end

if nargin < 3 || isempty(nBoot)
    nBoot = 200;
end

if nargin < 4 || isempty(doNull)
    doNull = false;
end

validateattributes(nBins, {'numeric'}, ...
    {'scalar', 'integer', '>=', 3});

validateattributes(nBoot, {'numeric'}, ...
    {'scalar', 'integer', '>=', 2});

dt = 0.07;             % Segundos entre frames.
qLo = 0.05;            % Cuantil inferior de la rejilla.
qHi = 0.95;            % Cuantil superior de la rejilla.
minPtsB = 30;          % Minimo de incrementos por bin en B.
lagB = 1;              % Mantener en 1 para comparar A y B al mismo lag.
nNull = 20;            % Numero de permutaciones opcionales.

% Para reproducibilidad, puedes activar esta linea:
% rng(1, 'twister');

%% 1) LEER CONDICIONES Y COMPROBAR NOMBRES

[celulas, cellFields, subVars, all_means_k] = ...
    termo_readConditions(data, 'Anisotropy');

K = numel(subVars);

iF = find(strcmp(subVars, 'Fixed'));
iL = find(strcmp(subVars, 'Living'));

if numel(iF) ~= 1 || numel(iL) ~= 1
    error('termo_testEPR:Condiciones', ...
        'Deben existir las condiciones Fixed y Living exactamente una vez.');
end

%% 2) EXTRAER SERIES Y COMPROBAR LOS DATOS

[vals, dx, x0] = ...
    termo_extractIncrements(celulas, cellFields, subVars);

nCells = zeros(K, 1);

for k = 1:K
    nCells(k) = numel(cellFields{k});

    if nCells(k) < 2
        error('termo_testEPR:PocasCelulas', ...
            'La condicion %s necesita al menos dos celulas.', subVars{k});
    end

    for i = 1:nCells(k)
        v = vals{k,i};

        if ~isnumeric(v) || ~isreal(v) || ...
                numel(v) < 3 || any(~isfinite(v(:)))

            error('termo_testEPR:SerieInvalida', ...
                ['Serie invalida en %s, celula %s. ' ...
                 'Revisa longitud, NaN e Inf antes del analisis.'], ...
                subVars{k}, cellFields{k}{i});
        end
    end
end

%% 3) REJILLA: MISMA PARA A Y B DENTRO DE CADA CONDICION
% Cada condicion conserva su propio rango.
% Los bordes se mantienen fijos durante el bootstrap.

edges_cond = struct();

for k = 1:K
    x = all_means_k{k};

    lo = quantile(x, qLo);
    hi = quantile(x, qHi);

    if ~isfinite(lo) || ~isfinite(hi) || hi <= lo
        error('termo_testEPR:RangoInvalido', ...
            'Rango percentil degenerado en %s.', subVars{k});
    end

    edges_cond.(subVars{k}) = linspace(lo, hi, nBins + 1);
end

idxBins = termo_binTrajectories( ...
    x0, edges_cond, subVars, cellFields);

%% 4) VERSION A: CALCULO POR CELULA
% Usa las funciones originales, sin modificarlas.

[aA, DA] = termo_computeDriftDiffusion( ...
    dx, idxBins, edges_cond, subVars, cellFields, dt);

[JA, PA] = termo_computeFlux( ...
    celulas, cellFields, subVars, edges_cond, aA, DA);

% Captura la impresion de termo_computeEPR para evitar duplicar el informe.
evalc(['[EPRcell_A, EPRcond_A] = termo_computeEPR(' ...
    'JA, DA, PA, edges_cond, subVars, cellFields);']);

EPRcond_A = EPRcond_A(:);

% Guardar los valores utilizables para bootstrap y diagnostico.
valuesA = cell(K, 1);
medianA = nan(K, 1);
nValidA = zeros(K, 1);

for k = 1:K
    v = [EPRcell_A{k,1:nCells(k)}];
    v = v(:);
    valid = isfinite(v);

    valuesA{k} = v(valid);
    nValidA(k) = nnz(valid);

    if nValidA(k) < nCells(k)
        warning('termo_testEPR:EPRnoValido', ...
            '%s: solo %d de %d EPR por celula son finitos.', ...
            subVars{k}, nValidA(k), nCells(k));
    end

    if nValidA(k) < 2
        error('termo_testEPR:PocosEPRValidos', ...
            'No hay suficientes EPR finitos en %s.', subVars{k});
    end

    EPRcond_A(k) = mean(valuesA{k});
    medianA(k) = median(valuesA{k});
end

%% 5) VERSION B: CALCULO AGRUPADO
% Une incrementos calculados DENTRO de cada celula.
% No crea incrementos artificiales entre celulas.

EPRcond_B = nan(K, 1);
EPRbins_B = cell(K, 1);
infoB = cell(K, 1);

for k = 1:K
    [EPRcond_B(k), EPRbins_B{k}, infoB{k}] = ...
        eprPooledCond( ...
        vals(k,1:nCells(k)), ...
        edges_cond.(subVars{k}), dt, lagB, minPtsB);
end

%% 6) BOOTSTRAP SOBRE CELULAS
% A: remuestrear EPR por celula.
% B: remuestrear series completas y recalcular a, D, P y EPR.
%
% Los intervalos quedan condicionados a los bordes de la seccion 3.
% No se remuestrean frames individuales.

bootA = nan(nBoot, K);
bootB = nan(nBoot, K);

for bt = 1:nBoot
    for k = 1:K

        v = valuesA{k};
        idsA = randi(numel(v), numel(v), 1);
        bootA(bt,k) = mean(v(idsA));

        idsB = randi(nCells(k), 1, nCells(k));

        bootB(bt,k) = eprPooledCond( ...
            vals(k,idsB), ...
            edges_cond.(subVars{k}), dt, lagB, minPtsB);
    end
end

%% 7) PERMUTACION TEMPORAL OPCIONAL
% Diagnostico exploratorio, NO calibracion concluyente del ruido.
%
% Permutar destruye las correlaciones temporales y cambia la dinamica
% de los incrementos. Su resultado no debe usarse como umbral automatico
% para declarar produccion de entropia fisica.

nullB = [];

if doNull
    nullB = nan(nNull, K);

    for s = 1:nNull
        for k = 1:K
            shuffled = cell(1, nCells(k));

            for i = 1:nCells(k)
                v = vals{k,i}(:);
                shuffled{i} = v(randperm(numel(v)));
            end

            nullB(s,k) = eprPooledCond( ...
                shuffled, ...
                edges_cond.(subVars{k}), dt, lagB, minPtsB);
        end
    end
end

%% 8) INTERVALOS Y DIFERENCIAS
% Punto central: diferencia observada, NO media del bootstrap.
% IC: percentiles 2.5 y 97.5 de las diferencias bootstrap.

CI_A = nan(2, K);
CI_B = nan(2, K);
nValidBootB = zeros(K, 1);

for k = 1:K
    CI_A(:,k) = finiteCI(bootA(:,k));
    CI_B(:,k) = finiteCI(bootB(:,k));
    nValidBootB(k) = nnz(isfinite(bootB(:,k)));

    if nValidBootB(k) < nBoot
        warning('termo_testEPR:BootstrapInvalido', ...
            '%s: %d de %d replicas B son finitas.', ...
            subVars{k}, nValidBootB(k), nBoot);
    end
end

dA = bootA(:,iL) - bootA(:,iF);
dB = bootB(:,iL) - bootB(:,iF);

ciDiffA = finiteCI(dA);
ciDiffB = finiteCI(dB);

deltaA = EPRcond_A(iL) - EPRcond_A(iF);
deltaB = EPRcond_B(iL) - EPRcond_B(iF);

pRanksum = ranksum(valuesA{iF}, valuesA{iL});

%% 9) GUARDAR RESULTADOS
% EPRbins_B: densidad J^2/(D*P), antes de integrar.
% contribution_B: contribucion integrada de cada bin.
% infoB: conteos, a, D, P, J y regularizaciones por bin.

res = struct();

res.subVars = subVars;
res.nCells = nCells;
res.nBins = nBins;
res.dt = dt;
res.lagB = lagB;
res.minPtsB = minPtsB;
res.quantiles = [qLo qHi];
res.edges = edges_cond;

res.EPR_A = EPRcond_A;
res.EPR_A_med = medianA;
res.EPRcell_A = EPRcell_A;
res.valuesA = valuesA;
res.nValidA = nValidA;

res.EPR_B = EPRcond_B;
res.EPRbins_B = EPRbins_B;
res.infoB = infoB;

res.CI_A = CI_A;
res.CI_B = CI_B;
res.diffA = [deltaA, ciDiffA(:).'];
res.diffB = [deltaB, ciDiffB(:).'];
res.p_ranksum_A = pRanksum;

res.bootA = bootA;
res.bootB = bootB;
res.nValidBootB = nValidBootB;
res.nullB = nullB;

res.contribution_B = cell(K, 1);
res.dominantBin_B = nan(K, 1);
res.dominantFraction_B = nan(K, 1);

for k = 1:K
    c = EPRbins_B{k} .* diff(edges_cond.(subVars{k}));
    res.contribution_B{k} = c;

    if all(isfinite(c)) && sum(c) > 0
        [largest, bd] = max(c);

        res.dominantBin_B(k) = bd;
        res.dominantFraction_B(k) = largest / sum(c);
    end
end

%% 10) INFORME Y BIN DOMINANTE

fprintf('\n=== nBins = %d | nBoot = %d ===\n', nBins, nBoot);

fprintf('A media   : Fixed %.3g | Living %.3g\n', ...
    EPRcond_A(iF), EPRcond_A(iL));

fprintf('A mediana : Fixed %.3g | Living %.3g\n', ...
    medianA(iF), medianA(iL));

fprintf('B agrupado: Fixed %.3g | Living %.3g\n', ...
    EPRcond_B(iF), EPRcond_B(iL));

fprintf(['Living-Fixed A: %.3g | IC95 [%.3g, %.3g]' ...
    ' | ranksum p = %.3g\n'], ...
    deltaA, ciDiffA(1), ciDiffA(2), pRanksum);

fprintf('Living-Fixed B: %.3g | IC95 [%.3g, %.3g]\n', ...
    deltaB, ciDiffB(1), ciDiffB(2));

for k = 1:K
    fprintf('\n--- B: %s ---\n', subVars{k});

    fprintf('Incrementos por bin: %s\n', ...
        mat2str(infoB{k}.n));

    fprintf('Bins con menos de %d incrementos: %d de %d\n', ...
        minPtsB, nnz(infoB{k}.n < minPtsB), nBins);

    fprintf('Bins con D reemplazada por eps: %d\n', ...
        nnz(infoB{k}.Dreplaced));

    bd = res.dominantBin_B(k);

    if isfinite(bd)
        z = infoB{k};

        fprintf('Bin dominante: %d de %d | contribucion %.4f%%\n', ...
            bd, nBins, 100 * res.dominantFraction_B(k));

        fprintf('x = %.6g | n = %d | a = %.6g | D = %.6g\n', ...
            z.xmid(bd), z.n(bd), z.a(bd), z.D(bd));

        fprintf('P = %.6g | J = %.6g | D*P bruto = %.6g\n', ...
            z.P(bd), z.J(bd), z.denRaw(bd));

        fprintf('D*P usado = %.6g | piso aplicado = %d\n', ...
            z.den(bd), z.denFloored(bd));
    else
        fprintf('No hay un bin dominante finito identificable.\n');
    end
end

if doNull
    fprintf('\nPermutacion temporal, mediana B:\n');

    for k = 1:K
        v = nullB(:,k);
        v = v(isfinite(v));

        if isempty(v)
            medNull = NaN;
        else
            medNull = median(v);
        end

        fprintf('%s: %.6g\n', subVars{k}, medNull);
    end

    fprintf(['Aviso: la permutacion temporal no constituye ' ...
        'un nivel de ruido fisico validado.\n']);
end

if nBoot < 200
    fprintf('\nAviso: %d replicas sirven solo como prueba rapida.\n', nBoot);
end

%% 11) FIGURAS RESUMEN

figure('Color', 'w', 'Name', 'Comparacion EPR A y B');

subplot(1,2,1);

bar([ ...
    EPRcond_A([iF iL]), ...
    medianA([iF iL]), ...
    EPRcond_B([iF iL])]);

set(gca, ...
    'XTick', [1 2], ...
    'XTickLabel', {'Fixed', 'Living'}, ...
    'YScale', 'log');

legend({'A media', 'A mediana', 'B agrupado'}, ...
    'Location', 'best');

ylabel('Estimador EPR');
title(sprintf('EPR global: %d bins', nBins));
grid on;

subplot(1,2,2);

vF = valuesA{iF};
vL = valuesA{iL};

groups = [ ...
    repmat({'Fixed'}, numel(vF), 1); ...
    repmat({'Living'}, numel(vL), 1)];

boxplot([vF; vL], groups);

set(gca, 'YScale', 'log');
ylabel('Estimador EPR');
title('A: distribucion por celula');
grid on;

figure('Color', 'w', 'Name', 'Contribucion por bin');
hold on;

cols = lines(K);

for k = 1:K
    plot(infoB{k}.xmid, res.contribution_B{k}, '-o', ...
        'Color', cols(k,:), ...
        'LineWidth', 1.5, ...
        'DisplayName', subVars{k});
end

set(gca, 'YScale', 'log');
xlabel('Anisotropy');
ylabel('Contribucion integrada al EPR');
title('B: donde se concentra el EPR');
legend('Location', 'best');
grid on;

end


%% FUNCION LOCAL 1: EPR AGRUPADO Y DIAGNOSTICO

function [EPR, EPRbins, info] = ...
    eprPooledCond(vals_k, edges_k, dt, lag, minPts)
% Conserva el estimador anterior para poder diagnosticar sus problemas.
% Devuelve valores brutos y regularizados por separado.
%
% Los incrementos se calculan dentro de cada celula antes de agrupar.

if nargin < 4 || isempty(lag)
    lag = 1;
end

if nargin < 5 || isempty(minPts)
    minPts = 30;
end

validateattributes(lag, {'numeric'}, ...
    {'scalar', 'integer', 'positive'});

edges_k = edges_k(:).';
nB = numel(edges_k) - 1;

xmid = 0.5 * (edges_k(1:end-1) + edges_k(2:end));
dtLag = lag * dt;

%% L1) SERIES E INCREMENTOS POR CELULA

nCell = numel(vals_k);

dxParts = cell(nCell, 1);
x0Parts = cell(nCell, 1);
xParts = cell(nCell, 1);

for i = 1:nCell
    v = vals_k{i}(:);

    if numel(v) <= lag
        error('termo_testEPR:LagGrande', ...
            'El lag debe ser menor que la longitud de cada serie.');
    end

    dxParts{i} = v(1+lag:end) - v(1:end-lag);
    x0Parts{i} = v(1:end-lag);
    xParts{i} = v;
end

dx_all = vertcat(dxParts{:});
x0_all = vertcat(x0Parts{:});
x_all = vertcat(xParts{:});

%% L2) ESTIMACIONES BRUTAS POR BIN

aRaw = nan(1, nB);
DRaw = nan(1, nB);
nPts = zeros(1, nB);

for b = 1:nB
    if b < nB
        inside = x0_all >= edges_k(b) & ...
                 x0_all < edges_k(b+1);
    else
        inside = x0_all >= edges_k(b) & ...
                 x0_all <= edges_k(b+1);
    end

    nPts(b) = nnz(inside);

    if nPts(b) < minPts
        continue;
    end

    increments = dx_all(inside);

    aRaw(b) = mean(increments) / dtLag;
    DRaw(b) = var(increments, 1) / (2 * dtLag);
end

%% L3) INTERPOLACION Y REGULARIZACION
% Se conserva para reproducir el calculo anterior.
% info permite detectar donde esta sustituyendo datos ausentes.

a = fillmissing(aRaw, 'linear', 'EndValues', 'nearest');
D = fillmissing(DRaw, 'linear', 'EndValues', 'nearest');

Dreplaced = D <= 0 | ~isfinite(D);
D(Dreplaced) = eps;

%% L4) DENSIDAD DE TODA LA POBLACION

f = ksdensity(x_all, xmid);
Praw = f(:).';

P = max(Praw, 1e-8);

%% L5) FLUJO Y CONTRIBUCION AL EPR

J = a .* P - gradient(D .* P, xmid);

denRaw = D .* P;
den = denRaw;

denFloored = den < 1e-12;
den(denFloored) = 1e-12;

EPRbins = J.^2 ./ den;

% No convertir silenciosamente bins invalidos en contribuciones cero.
if all(isfinite(EPRbins))
    EPR = sum(EPRbins .* diff(edges_k));
else
    EPR = NaN;
end

%% L6) DIAGNOSTICOS QUE SE GUARDAN EN r.infoB

info = struct();

info.xmid = xmid;
info.n = nPts;

info.aRaw = aRaw;
info.DRaw = DRaw;

info.a = a;
info.D = D;

info.Praw = Praw;
info.P = P;
info.J = J;

info.denRaw = denRaw;
info.den = den;

info.Dreplaced = Dreplaced;
info.denFloored = denFloored;
info.lowCount = nPts < minPts;
info.lag = lag;
info.dtLag = dtLag;

end


%% FUNCION LOCAL 2: INTERVALO PERCENTIL CON VALORES FINITOS

function limits = finiteCI(x)

x = x(isfinite(x));

if numel(x) < 2
    limits = [NaN; NaN];
else
    limits = prctile(x, [2.5 97.5]);
    limits = limits(:);
end

end