function [subTables, report] = splitTableByCells(T, variables, cleanOutliers, win, thr)
nVars  = numel(variables);
nCells = floor(numel(T.Properties.VariableNames) / nVars);
subTables = cell(1, nCells);
report = zeros(nCells, 2);            % [nOutliers, porcentaje]

for k = 1:nCells
    subTables{k} = T(:, 1:nVars);
    subTables{k}.Properties.VariableNames = variables;
    T(:, 1:nVars) = [];

    if cleanOutliers
        y = subTables{k}.Mean;
        [~, isOut] = filloutliers(y, 'linear', 'movmedian', win, ...
                                  'ThresholdFactor', thr);
        subTables{k}.Mean_isOutlier = isOut;

        for v = ["Mean","Skew","Kurt"]       % misma máscara en las tres
            col = subTables{k}.(v);
            col(isOut) = NaN;
            subTables{k}.(v) = fillmissing(col, 'linear', 'EndValues', 'nearest');
        end
        report(k,:) = [nnz(isOut), 100*nnz(isOut)/numel(isOut)];
    end
end
end