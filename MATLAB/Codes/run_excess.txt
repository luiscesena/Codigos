function R = run_excess(data, nB, nRep, method)
global NBINS_OVERRIDE
NBINS_OVERRIDE = nB;
dLin = centerData(data, 'linear');

out = [];  evalc('out = Termo(dLin);');  close all
real = perCell(out);
surr = cellfun(@(a) nan(numel(a), nRep), real, 'UniformOutput', false);

for r = 1:nRep
    dS = makeSurrogate(data, method);
    evalc('out = Termo(dS);');  close all
    s = perCell(out);
    for k = 1:2, surr{k}(:, r) = s{k}; end
    fprintf('rep %d/%d\n', r, nRep);
end
NBINS_OVERRIDE = [];

ex = cell(1, 2);
for k = 1:2
    ex{k} = real{k} ./ mean(surr{k}, 2, 'omitnan');
    ex{k} = ex{k}(isfinite(ex{k}));
end
sv = out.subVars;
for k = 1:2
    fprintf('%s: n=%d | exceso mediano %.2f | rango [%.2f, %.2f]\n', ...
        sv{k}, numel(ex{k}), median(ex{k}), min(ex{k}), max(ex{k}));
end
b1 = bootstrp(2000, @median, ex{1});  b2 = bootstrp(2000, @median, ex{2});
ci = prctile(b2./b1, [2.5 97.5]);
p  = ranksum(ex{1}, ex{2});
fprintf('Exceso Living/Fixed = %.2f  IC95%% [%.2f, %.2f] | p = %.3g\n', ...
    median(ex{2})/median(ex{1}), ci(1), ci(2), p);

figure;
boxchart([ones(size(ex{1})); 2*ones(size(ex{2}))], log10([ex{1}; ex{2}]));
yline(0, '--'); xticks([1 2]); xticklabels(sv);
ylabel('log_{10} (EPR real / EPR sustituto)');
title(sprintf('nBins=%d, %s, p=%.3g', nB, method, p));
R = struct('ex', {ex}, 'p', p, 'ci', ci);
end

function v = perCell(out)
v = cell(1, 2);
for k = 1:2
    c = out.EPR_cell(k, :);
    x = nan(1, numel(c));
    for i = 1:numel(c)
        if ~isempty(c{i}), x(i) = c{i}; end
    end
    v{k} = x(:);
end
end