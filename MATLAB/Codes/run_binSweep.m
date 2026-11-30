function T = run_binSweep(data, binList)
global NBINS_OVERRIDE
modes = {'linear','mean'};
T = table();

for m = 1:numel(modes)
    dC = centerData(data, modes{m});
    for b = binList
        NBINS_OVERRIDE = b;
        out = [];
        evalc('out = Termo(dC);');
        close all

        sv = out.subVars;  v = cell(1,2);
        for k = 1:2
            c = out.EPR_cell(k,:);
            v{k} = cell2mat(c(~cellfun(@isempty,c)))';
        end
        b1 = bootstrp(2000, @median, v{1});
        b2 = bootstrp(2000, @median, v{2});
        ci = prctile(b2./b1, [2.5 97.5]);

        T = [T; table(string(modes{m}), b, median(v{1}), median(v{2}), ...
            median(v{2})/median(v{1}), ci(1), ci(2), ranksum(v{1},v{2}), ...
            'VariableNames', {'modo','nBins','medFixed','medLiving', ...
            'cociente','ciLo','ciHi','p'})];
        fprintf('%s nBins=%d: F %.2f | L %.2f | ratio %.2f [%.2f, %.2f] | p=%.3g\n', ...
            modes{m}, b, T.medFixed(end), T.medLiving(end), T.cociente(end), ...
            ci(1), ci(2), T.p(end));
    end
end
NBINS_OVERRIDE = [];

figure; tiledlayout(1,2);
for m = 1:numel(modes)
    s = T(T.modo == string(modes{m}), :);
    nexttile; loglog(s.nBins, s.medFixed, '-ob', s.nBins, s.medLiving, '-sr');
    xlabel('nBins'); ylabel('mediana EPR por celula'); title(modes{m});
    legend('Fixed','Living','Location','northwest'); grid on
end
end