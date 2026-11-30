function dataC = centerData(data, mode)
% mode: 'mean' (resta la media) | 'linear' (resta tendencia lineal)
dataC = data;
T = dataC.Anisotropy;                       % solo Anisotropy se usa en Termo
for j = 1:width(T)                          % condiciones
    for k = 1:width(T.(j))                  % células
        t = T.(j){1,k}{1};
        y = t.Mean;  x = (1:numel(y))';
        switch mode
            case 'mean',   t.Mean = y - mean(y,'omitnan');
            case 'linear', p = polyfit(x(~isnan(y)), y(~isnan(y)), 1);
                t.Mean = y - polyval(p, x);
        end
        T.(j){1,k}{1} = t;
    end
end
dataC.Anisotropy = T;
end