function S = run_surrSweep(data, binList, nRep)
global NBINS_OVERRIDE
S = table();
dLin = centerData(data, 'linear');

for b = binList
    NBINS_OVERRIDE = b;
    out = [];
    evalc('out = Termo(dLin);');  close all
    [mF, mL] = medEPR(out);
    S = [S; table("real", b, 0, mF, mL, ...
        'VariableNames', {'tipo','nBins','rep','medFixed','medLiving'})];

    for r = 1:nRep
        dS = makeSurrogate(data);
        evalc('out = Termo(dS);');  close all
        [mF, mL] = medEPR(out);
        S = [S; table("surr", b, r, mF, mL, ...
            'VariableNames', {'tipo','nBins','rep','medFixed','medLiving'})];
    end
    fprintf('nBins=%d hecho\n', b);
end
NBINS_OVERRIDE = [];

figure; tiledlayout(1,2);
cond = {'medFixed','Fixed'; 'medLiving','Living'};
for c = 1:2
    nexttile; hold on
    R = S(S.tipo=="real", :);
    loglog(R.nBins, R.(cond{c,1}), '-ok', 'LineWidth', 1.5);
    for b = unique(S.nBins)'
        q = S.(cond{c,1})(S.tipo=="surr" & S.nBins==b);
        plot(b*ones(size(q)), q, '.', 'Color', [0.8 0.3 0.3], 'MarkerSize', 14);
    end
    set(gca,'XScale','log','YScale','log'); grid on
    xlabel('nBins'); ylabel('mediana EPR'); title(cond{c,2});
    legend('real', 'sustitutos', 'Location', 'northwest');
end
end

function [mF, mL] = medEPR(out)
v = cell(1,2);
for k = 1:2
    c = out.EPR_cell(k,:);
    v{k} = cell2mat(c(~cellfun(@isempty, c)))';
end
mF = median(v{1});  mL = median(v{2});
end