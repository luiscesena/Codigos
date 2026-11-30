function res = run_stepA(data)
% Compara EPR por célula entre condiciones con rejilla común,
% para centrado 'linear' y 'mean'.

modes = {'linear', 'mean'};
res = struct();

for m = 1:numel(modes)
    dC  = centerData(data, modes{m});
    out = Termo(dC);
    close all

    sv = out.subVars;
    v  = cell(1, numel(sv));
    for k = 1:numel(sv)
        c = out.EPR_cell(k, :);
        v{k} = cell2mat(c(~cellfun(@isempty, c)))';
    end

    e1 = out.edges.(sv{1});  e2 = out.edges.(sv{2});
    fprintf('\n=== %s ===\n', modes{m});
    fprintf('Rejilla identica: %d | bins: %d | ancho: %.3g | rango: [%.3g, %.3g]\n', ...
        isequal(e1, e2), numel(e1)-1, e1(2)-e1(1), e1(1), e1(end));

    for k = 1:numel(sv)
        fprintf('%s: n=%d | mediana %.2f | media %.1f | max %.0f\n', ...
            sv{k}, numel(v{k}), median(v{k}), mean(v{k}), max(v{k}));
    end

    p = ranksum(v{1}, v{2});
    b1 = bootstrp(2000, @median, v{1});
    b2 = bootstrp(2000, @median, v{2});
    ci = prctile(b2 ./ b1, [2.5 97.5]);
    fprintf('Cociente de medianas %s/%s = %.2f  IC95%% [%.2f, %.2f] | p = %.3g\n', ...
        sv{2}, sv{1}, median(v{2})/median(v{1}), ci(1), ci(2), p);

    figure;
    boxchart([ones(size(v{1})); 2*ones(size(v{2}))], log10([v{1}; v{2}]));
    xticks([1 2]); xticklabels(sv); ylabel('log_{10} EPR por celula');
    title(sprintf('%s | rejilla comun | p = %.3g', modes{m}, p));

    res.(modes{m}) = struct('EPR', {v}, 'p', p, 'ci', ci, 'edges', e1);
end
end