function R = run_temporalEPR(data, nB, winFrames, stepFrames, dt, useSurr)
if nargin < 2, nB = 5;           end
if nargin < 3, winFrames = 220;  end
if nargin < 4, stepFrames = 110; end
if nargin < 5, dt = 0.070;       end
if nargin < 6, useSurr = false;  end

if useSurr
    dC = makeSurrogate(data, 'iaaft');
else
    dC = centerData(data, 'linear');
end
T = dC.Anisotropy;
names = T.Properties.VariableNames;
nCond = width(T);

nW = inf;
for j = 1:nCond
    for k = 1:width(T.(j))
        N  = numel(T.(j){1,k}{1}.Mean);
        nW = min(nW, floor((N - winFrames)/stepFrames) + 1);
    end
end
tc = ((0:nW-1)*stepFrames + winFrames/2)';

EPR = cell(1,nCond);  SD = cell(1,nCond);
for j = 1:nCond
    nC = width(T.(j));
    EPR{j} = nan(nC, nW);  SD{j} = nan(nC, nW);
    for k = 1:nC
        y = T.(j){1,k}{1}.Mean;
        for w = 1:nW
            i0 = (w-1)*stepFrames + 1;
            yw = y(i0:i0+winFrames-1);
            SD{j}(k,w) = std(yw);
            edges = quantile(yw, linspace(0, 1, nB+1));
            if numel(unique(edges)) < nB + 1, continue; end
            xmid = 0.5*(edges(1:end-1) + edges(2:end));
            dxb  = diff(edges);

            dx = diff(yw);  x0 = yw(1:end-1);
            ib = discretize(x0, edges);
            a = nan(1,nB);  D = nan(1,nB);
            for b = 1:nB
                m = ib == b;
                if nnz(m) >= 5
                    a(b) = mean(dx(m)) / dt;
                    D(b) = var(dx(m), 1) / (2*dt);
                end
            end
            P  = max(ksdensity(yw, xmid), 1e-8);  P = P(:)';
            DP = D .* P;
            J  = a .* P - gradient(DP, xmid);
            e  = J.^2 ./ (D .* P);
            ok = isfinite(e) & D > 0;
            EPR{j}(k,w) = sum(e(ok) .* dxb(ok));
        end
    end
end

p = nan(nW,1);  med = nan(nW,2);  ci = nan(nW,2);
band = nan(nW,2,2);
for w = 1:nW
    v1 = EPR{1}(:,w);  v1 = v1(isfinite(v1));
    v2 = EPR{2}(:,w);  v2 = v2(isfinite(v2));
    med(w,:) = [median(v1) median(v2)];
    p(w) = ranksum(v1, v2);
    b1 = bootstrp(1000, @median, v1);  b2 = bootstrp(1000, @median, v2);
    ci(w,:) = prctile(b2./b1, [2.5 97.5]);
    band(w,1,:) = prctile(b1, [2.5 97.5]);
    band(w,2,:) = prctile(b2, [2.5 97.5]);
end
[ps, ix] = sort(p);  m = numel(ps);
qs = flipud(cummin(flipud(ps .* m ./ (1:m)')));
q = nan(size(p));  q(ix) = min(qs, 1);

fprintf('\nnBins=%d | ventana=%d | paso=%d | surrogados=%d\n', nB, winFrames, stepFrames, useSurr);
fprintf('%6s %9s %9s %7s %16s %8s %8s\n', 't(fr)', names{1}, names{2}, 'L/F', 'IC95', 'p', 'q(FDR)');
for w = 1:nW
    fprintf('%6.0f %9.2f %9.2f %7.2f [%5.2f, %5.2f] %8.3g %8.3g\n', ...
        tc(w), med(w,1), med(w,2), med(w,2)/med(w,1), ci(w,1), ci(w,2), p(w), q(w));
end
fprintf('EPR mediano global: %s %.2f | %s %.2f\n', names{1}, median(EPR{1}(:),'omitnan'), ...
    names{2}, median(EPR{2}(:),'omitnan'));

rho = cell(1,nCond);
for j = 1:nCond
    nC = size(EPR{j},1);  rho{j} = nan(nC,1);
    for k = 1:nC
        rho{j}(k) = corr(tc, EPR{j}(k,:)', 'type','Spearman', 'rows','complete');
    end
    fprintf('%s: rho mediano %.2f | p(signrank vs 0) = %.3g\n', ...
        names{j}, median(rho{j},'omitnan'), signrank(rho{j}(isfinite(rho{j}))));
end
fprintf('rho Fixed vs Living: p(ranksum) = %.3g\n', ...
    ranksum(rho{1}(isfinite(rho{1})), rho{2}(isfinite(rho{2}))));

col = [0 0 1; 1 0 0];
figure; tiledlayout(1,2);
nexttile; hold on
for j = 1:2
    fill([tc; flipud(tc)], [squeeze(band(:,j,1)); flipud(squeeze(band(:,j,2)))], ...
         col(j,:), 'FaceAlpha',0.15, 'EdgeColor','none');
    plot(tc, med(:,j), '-o', 'Color', col(j,:), 'LineWidth', 1.5);
end
set(gca,'YScale','log'); grid on
xlabel('tiempo (frames)'); ylabel('mediana EPR por celula');
nexttile; hold on
for j = 1:2, plot(tc, median(SD{j},1,'omitnan'), '-o', 'Color', col(j,:)); end
grid on; xlabel('tiempo (frames)'); ylabel('desviacion tipica en la ventana'); legend(names{:});

R = struct('EPR',{EPR}, 'SD',{SD}, 'tc',tc, 'p',p, 'q',q, 'rho',{rho});
end