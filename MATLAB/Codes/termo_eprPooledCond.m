function [EPR, EPRbins, info] = eprPooledCond(vals_k, edges_k, dt, lag, minPts)
% EPRPOOLEDCOND  EPR de UNA condicion con a, D y P agrupados (poblacion).
% Entrada : vals_k  cell con las series de las celulas de la condicion
%           edges_k bordes de bin
%           dt      tiempo entre frames (s)
%           lag     (opcional) paso en frames para los incrementos. Defecto 1
%           minPts  (opcional) minimo de puntos por bin. Defecto 30
% Salida  : EPR (escalar), EPRbins (J^2/(D*P) por bin) e info (diagnostico)
if nargin < 4 || isempty(lag),    lag = 1;     end
if nargin < 5 || isempty(minPts), minPts = 30; end
dtl  = lag * dt;
nB   = numel(edges_k) - 1;
xmid = 0.5 * (edges_k(1:end-1) + edges_k(2:end));

% a) Agrupar incrementos y posiciones de todas las celulas
dx_all = []; x0_all = []; x_all = [];
for i = 1:numel(vals_k)
    v      = vals_k{i}(:);
    dx_all = [dx_all; v(1+lag:end) - v(1:end-lag)];
    x0_all = [x0_all; v(1:end-lag)];
    x_all  = [x_all;  v];
end

% b) Deriva y difusion por bin
a = nan(1, nB);  D = nan(1, nB);  nPts = zeros(1, nB);
for b = 1:nB
    if b < nB
        idx = x0_all >= edges_k(b) & x0_all <  edges_k(b+1);
    else
        idx = x0_all >= edges_k(b) & x0_all <= edges_k(b+1);
    end
    nPts(b) = nnz(idx);
    if nPts(b) < minPts, continue; end
    a(b) = mean(dx_all(idx)) / dtl;
    D(b) = var(dx_all(idx), 1) / (2 * dtl);
end
a = fillmissing(a, 'linear', 'EndValues', 'nearest');
D = fillmissing(D, 'linear', 'EndValues', 'nearest');
D(D <= 0 | ~isfinite(D)) = eps;

% c) P de la poblacion (KDE) en los centros de bin
f = ksdensity(x_all, xmid);
P = max(f(:)', 1e-8);

% d) Flujo y EPR
J   = a .* P - gradient(D .* P, xmid);
den = D .* P;  den(den < 1e-12) = 1e-12;
EPRbins = J.^2 ./ den;
EPR     = sum(EPRbins .* diff(edges_k), 'omitnan');

info = struct('xmid', xmid, 'n', nPts, 'a', a, 'D', D, 'P', P, 'J', J, 'den', den);
end