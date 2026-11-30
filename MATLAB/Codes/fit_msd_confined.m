function [T, S] = fit_msd_confined(data, dt, xmax)
if nargin < 2, dt = 0.070; end
if nargin < 3, xmax = inf;  end

M = data.MSD;
names = M.Properties.VariableNames;
nCond = width(M);

m1 = @(p,x) exp(p(1)).*(1 - exp(-x./exp(p(2))));
m2 = @(p,x) p(1) + exp(p(2)).*(1 - exp(-x./exp(p(3))));
m3 = @(p,x) exp(p(1)).*x.^p(2);
opt = statset('MaxIter', 1000, 'Display', 'off');
ws = warning('off', 'all');  cleanupObj = onCleanup(@() warning(ws)); %#ok<NASGU>
errMsg = '';  nFail = 0;

rows = struct('cond',{},'cell',{},'n',{},'neg',{}, ...
    'A',{},'tau',{},'R2_1',{},'b2',{},'A2',{},'tau2',{},'K',{},'alpha',{}, ...
    'AICc1',{},'AICc2',{},'AICc3',{},'best',{},'saturated',{});
curves = cell(nCond,1);

for j = 1:nCond
    nC = width(M.(j));
    curves{j} = cell(nC,1);
    for k = 1:nC
        tb = M.(j){1,k}{1};
        x = double(tb.Frame(:));  y = double(tb.Mean(:));
        ok = isfinite(x) & isfinite(y) & x > 0 & x <= xmax;
        x = x(ok);  y = y(ok);  n = numel(x);
        r = struct('cond',names{j},'cell',k,'n',n,'neg',false, ...
            'A',NaN,'tau',NaN,'R2_1',NaN,'b2',NaN,'A2',NaN,'tau2',NaN, ...
            'K',NaN,'alpha',NaN,'AICc1',NaN,'AICc2',NaN,'AICc3',NaN, ...
            'best',"",'saturated',false);
        if n < 20, rows(end+1) = r; continue; end %#ok<AGROW>

        ymax = max(y);
        r.neg = any(y < -0.01*ymax);
        i63 = find(y >= 0.63*ymax, 1, 'first');  t0 = max(x(i63), 1);
        sst = sum((y - mean(y)).^2);
        aicc = @(rss,kp) n*log(rss/n) + 2*kp + 2*kp*(kp+1)/(n-kp-1);

        yf1 = nan(n,1);
        try
            b1 = nlinfit(x, y, m1, [log(ymax) log(t0)], opt);
            yf1 = m1(b1, x);  rss1 = sum((y - yf1).^2);
            r.A = exp(b1(1));  r.tau = exp(b1(2));
            r.R2_1 = 1 - rss1/sst;  r.AICc1 = aicc(rss1, 3);
        catch ME
            nFail = nFail + 1;  if isempty(errMsg), errMsg = ME.message; end
        end
        try
            b2 = nlinfit(x, y, m2, [0 log(ymax) log(t0)], opt);
            rss2 = sum((y - m2(b2, x)).^2);
            r.b2 = b2(1);  r.A2 = exp(b2(2));  r.tau2 = exp(b2(3));
            r.AICc2 = aicc(rss2, 4);
        catch ME
            nFail = nFail + 1;  if isempty(errMsg), errMsg = ME.message; end
        end
        try
            b3 = nlinfit(x, y, m3, [log(ymax/sqrt(max(x))) 0.5], opt);
            rss3 = sum((y - m3(b3, x)).^2);
            r.K = exp(b3(1));  r.alpha = b3(2);
            r.AICc3 = aicc(rss3, 3);
        catch ME
            nFail = nFail + 1;  if isempty(errMsg), errMsg = ME.message; end
        end

        [~, ib] = min([r.AICc1 r.AICc2 r.AICc3]);
        lbl = ["confinado","confinado+offset","anomalo"];
        if ~all(isnan([r.AICc1 r.AICc2 r.AICc3])), r.best = lbl(ib); end
        r.saturated = isfinite(r.tau) && r.tau < 0.5*max(x);
        rows(end+1) = r; %#ok<AGROW>
        curves{j}{k} = struct('x',x,'y',y,'yf',yf1);
    end
end
T = struct2table(rows, 'AsArray', true);
T.tau_s = T.tau * dt;

fprintf('\n=== Resumen MSD (dt = %.3f s) ===\n', dt);
fprintf('Ajustes fallidos: %d | primer error: %s\n', nFail, errMsg);
v = struct();  S = struct();
for j = 1:nCond
    c = T(strcmp(T.cond, names{j}) & ~T.neg & isfinite(T.A), :);
    nExc = nnz(strcmp(T.cond, names{j}) & T.neg);
    fprintf('%s: n=%d | excluidas por MSD negativo: %d | saturadas: %d\n', ...
        names{j}, height(c), nExc, nnz(c.saturated));
    if height(c) > 0
        fprintf('   A mediana %.3g | tau mediana %.1f frames (%.2f s) | alpha mediano %.2f | R2 mediano %.3f\n', ...
            median(c.A), median(c.tau(c.saturated)), median(c.tau_s(c.saturated)), ...
            median(c.alpha,'omitnan'), median(c.R2_1,'omitnan'));
        bl = c.best;
        fprintf('   mejor modelo: confinado %d | confinado+offset %d | anomalo %d\n', ...
            nnz(bl=="confinado"), nnz(bl=="confinado+offset"), nnz(bl=="anomalo"));
    end
    v.(names{j}) = c;
end

if nCond >= 2 && height(v.(names{1})) > 0 && height(v.(names{2})) > 0
    a = v.(names{1});  b = v.(names{2});
    pA = ranksum(a.A, b.A);
    bA1 = bootstrp(2000, @median, a.A);  bA2 = bootstrp(2000, @median, b.A);
    ciA = prctile(bA2./bA1, [2.5 97.5]);
    fprintf('\nA: %s/%s = %.2f IC95 [%.2f, %.2f] | p = %.3g\n', names{2}, names{1}, ...
        median(b.A)/median(a.A), ciA(1), ciA(2), pA);
    ta = a.tau(a.saturated);  tb2 = b.tau(b.saturated);
    if numel(ta) >= 3 && numel(tb2) >= 3
        fprintf('tau (solo saturadas): %s mediana %.1f | %s mediana %.1f | p = %.3g\n', ...
            names{1}, median(ta), names{2}, median(tb2), ranksum(ta, tb2));
    else
        fprintf('tau: pocas celulas saturadas para comparar (%d y %d).\n', numel(ta), numel(tb2));
    end
    fprintf('alpha: %s mediana %.2f | %s mediana %.2f | p = %.3g\n', names{1}, ...
        median(a.alpha,'omitnan'), names{2}, median(b.alpha,'omitnan'), ...
        ranksum(a.alpha(isfinite(a.alpha)), b.alpha(isfinite(b.alpha))));
else
    fprintf('No hay ajustes validos en ambas condiciones: no se compara.\n');
    return
end

col = [0 0 1; 1 0 0; 0 0.7 0.7];
figure; tiledlayout(1,3);
nexttile; hold on
for j = 1:nCond
    for k = 1:numel(curves{j})
        cv = curves{j}{k};
        if isempty(cv), continue; end
        plot(cv.x, cv.y, 'Color', [col(j,:) 0.35]);
        plot(cv.x, cv.yf, 'k--', 'LineWidth', 0.5);
    end
end
grid on; xlabel('n (frames)'); ylabel('MSD'); title('datos y ajuste confinado');
nexttile; hold on
g = [];  yv = [];
for j = 1:nCond
    c = v.(names{j});  g = [g; j*ones(height(c),1)];  yv = [yv; log10(c.A)]; %#ok<AGROW>
end
boxchart(g, yv); xticks(1:nCond); xticklabels(names); ylabel('log_{10} A'); grid on
nexttile; hold on
g = [];  yv = [];
for j = 1:nCond
    c = v.(names{j});  c = c(c.saturated,:);
    g = [g; j*ones(height(c),1)];  yv = [yv; log10(c.tau)]; %#ok<AGROW>
end
if ~isempty(g)
    boxchart(g, yv); xticks(1:nCond); xticklabels(names);
    ylabel('log_{10} \tau (frames)'); grid on
end
end