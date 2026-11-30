function driftStats = diagnostico_deriva(data)
% Calcula R2, pendiente normalizada y diferencia entre mitades por celula.
% data: estructura con data.Anisotropy.Fixed y data.Anisotropy.Living,
%       cada una una tabla 1xN con variables cell1..cellN (tablas Nx10).

conds = {'Fixed','Living'};
driftStats = struct();

for c = 1:2
    cond = conds{c};
    T = data.Anisotropy.(cond);
    cells = T.Properties.VariableNames;
    n = numel(cells);

    R2 = nan(n,1); slopeNorm = nan(n,1); halfDiff = nan(n,1);

    for k = 1:n
        y = T.(cells{k}){:}.Mean;
        y = y(:);
        y = y(isfinite(y));
        N = numel(y);
        if N < 4, continue; end
        t = (1:N)';

        % Ajuste lineal
        p = polyfit(t, y, 1);
        r = y - polyval(p, t);

        sr = std(r);
        if sr == 0 || var(y) == 0, continue; end

        R2(k) = 1 - var(r)/var(y);
        slopeNorm(k) = abs(p(1)) * N / sr;
        halfDiff(k) = abs(mean(y(ceil(N/2)+1:end)) - mean(y(1:floor(N/2)))) / sr;
    end

    driftStats.(cond) = table(cells(:), R2, slopeNorm, halfDiff, ...
        'VariableNames', {'Cell','R2','SlopeNorm','HalfDiff'});
end

% Comparacion entre condiciones (Mann-Whitney)
pR2    = ranksum(driftStats.Fixed.R2,        driftStats.Living.R2);
pSlope = ranksum(driftStats.Fixed.SlopeNorm, driftStats.Living.SlopeNorm);
pHalf  = ranksum(driftStats.Fixed.HalfDiff,  driftStats.Living.HalfDiff);

driftStats.pValues = struct('R2', pR2, 'SlopeNorm', pSlope, 'HalfDiff', pHalf);

fprintf('\nMann-Whitney Fixed vs Living:\n');
fprintf('  R2:        p = %.4f\n', pR2);
fprintf('  SlopeNorm: p = %.4f\n', pSlope);
fprintf('  HalfDiff:  p = %.4f\n', pHalf);
end