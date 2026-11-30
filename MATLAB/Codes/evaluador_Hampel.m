function [pct, Tsum] = evaluador_Hampel(Anis_Fixed, Anis_Living, variables, thrList, winList)
% Barrido de parametros del filtro Hampel (movmedian) sobre la columna Mean.
% Anis_Fixed, Anis_Living: tablas crudas de Fiji, nVars columnas por celula.

if nargin < 3 || isempty(variables)
    variables = ["Frame","Area","Mean","StdDev","Min","Max","Median","Skew","Kurt"];
end
if nargin < 4 || isempty(thrList), thrList = [3 4 5 6 8 10]; end
if nargin < 5 || isempty(winList), winList = [6 9 15 21 ];      end

raw   = {Anis_Fixed, Anis_Living};
names = ["Fixed","Living"];
nV    = numel(variables);
iMean = find(variables == "Mean");

series = cell(1,2);
for c = 1:2
    T = raw{c};
    nCells = floor(width(T) / nV);
    series{c} = cell(1, nCells);
    for k = 1:nCells
        y = double(T{:, (k-1)*nV + iMean});
        series{c}{k} = y(isfinite(y));
    end
end

pct = nan(numel(winList), numel(thrList), 2);
for c = 1:2
    for w = 1:numel(winList)
        for t = 1:numel(thrList)
            p = zeros(1, numel(series{c}));
            for k = 1:numel(series{c})
                [~, isOut] = filloutliers(series{c}{k}, 'linear', 'movmedian', ...
                    winList(w), 'ThresholdFactor', thrList(t));
                p(k) = 100 * mean(isOut);
            end
            pct(w,t,c) = mean(p);
        end
    end
end

Tsum = cell(1,2);
for c = 1:2
    Tsum{c} = array2table(squeeze(pct(:,:,c)), ...
        'VariableNames', "thr" + thrList, 'RowNames', "win" + winList);
    fprintf('\n%s: %% medio de frames marcados\n', names(c));
    disp(Tsum{c});
end

figure; hold on
styles = {'-','--',':'};
col = [0 0 1; 1 0 0];
for c = 1:2
    for w = 1:numel(winList)
        plot(thrList, pct(w,:,c), 'Color', col(c,:), ...
            'LineStyle', styles{mod(w-1,3)+1}, 'Marker', 'o', ...
            'DisplayName', sprintf('%s, win=%d', names(c), winList(w)));
    end
end
%plot(thrList, 100*erfc(thrList/sqrt(2)), 'k-.', 'LineWidth', 1.2, ...
  %  'DisplayName', 'Gaussiano ideal');
%set(gca, 'YScale', 'log'); grid on
xlabel('thr (MAD escaladas)'); ylabel('% de frames marcados');
legend('Location', 'northeast');
title('Barrido Hampel: elegir donde la curva se aplana');
end