function subTables = splitTableByCells(T, variables, cleanOutliers, win, thr)
% Divide la tabla T en subtablas de numel(variables) columnas cada una.
% Aplica limpieza de outliers con filloutliers (Hampel) si cleanOutliers=true.
%
% INPUTS:
%   T              - tabla de MATLAB con columnas concatenadas por célula
%   variables      - string array con nombres de columna por célula
%   cleanOutliers  - logical: true aplica Hampel sobre columna Mean
%   win            - ventana del filtro Hampel (impar, ej: 9)
%   thr            - umbral MAD (ej: 3)
%
% OUTPUT:
%   subTables      - cell array {1 x nCells} con una tabla por célula

nVars  = numel(variables);
nCells = floor(numel(T.Properties.VariableNames) / nVars);

subTables = cell(1, nCells);

for k = 1:nCells
    subTables{k} = T(:, 1:nVars);
    subTables{k}.Properties.VariableNames = variables;
    T(:, 1:nVars) = [];

    if cleanOutliers
        y = subTables{k}.Mean;
        [yClean, isOutlier] = filloutliers(y, 'linear', ...
            'median', win, ...
            'ThresholdFactor', thr);
        subTables{k}.Mean_isOutlier_local = isOutlier;
        subTables{k}.Mean_clean           = yClean;
        subTables{k}.Mean                 = yClean;
    end
end

end