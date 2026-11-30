function R = msd_modelfree(data, Tm)
M = data.MSD;
names = M.Properties.VariableNames;
nCond = width(M);
R = struct();

for j = 1:nCond
    nC = width(M.(j));
    pl = nan(nC,1);  t50 = nan(nC,1);  neg = false(nC,1);
    for k = 1:nC
        tb = M.(j){1,k}{1};
        x = double(tb.Frame(:));  y = double(tb.Mean(:));
        ok = isfinite(x) & isfinite(y) & x > 0;
        x = x(ok);  y = y(ok);  n = numel(y);
        neg(k) = any(y < -0.01*max(y));
        pl(k) = mean(y(max(1, round(0.8*n)):end));
        i50 = find(y >= 0.5*pl(k), 1, 'first');
        if ~isempty(i50), t50(k) = x(i50); end
    end
    R.(names{j}) = table(pl, t50, neg);
    c = ~neg;
    fprintf('%s: n=%d | plateau mediano %.3g | t50 mediano %.1f frames\n', ...
        names{j}, nnz(c), median(pl(c)), median(t50(c), 'omitnan'));
end

a = R.(names{1});  a = a(~a.neg, :);
b = R.(names{2});  b = b(~b.neg, :);
b1 = bootstrp(2000, @median, a.pl);  b2 = bootstrp(2000, @median, b.pl);
ci = prctile(b2./b1, [2.5 97.5]);
fprintf('plateau libre de modelo: %s/%s = %.1f IC95 [%.1f, %.1f] | p = %.3g\n', ...
    names{2}, names{1}, median(b.pl)/median(a.pl), ci(1), ci(2), ranksum(a.pl, b.pl));
fprintf('t50: p = %.3g\n', ranksum(a.t50(isfinite(a.t50)), b.t50(isfinite(b.t50))));

if nargin > 1
    for j = 1:nCond
        c = Tm(strcmp(Tm.cond, names{j}) & ~Tm.neg & Tm.saturated, :);
        fprintf('%s tau (ajuste) cuantiles 10/25/50/75/90: %s\n', names{j}, ...
            mat2str(round(prctile(c.tau, [10 25 50 75 90]), 1)));
    end
end
end