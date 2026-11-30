function R = run_irreversibility(data, tauList, nBlocks)
% Asimetria de incrementos: s = mean(d^3)/std(d)^3 ; 0 si el proceso es reversible
if nargin < 3, nBlocks = 20; end
dLin = centerData(data, 'linear');
T = dLin.Anisotropy;
names = T.Properties.VariableNames;

R = struct();
for j = 1:width(T)
    nC = width(T.(j));
    Z = nan(nC, numel(tauList));  S = Z;
    for k = 1:nC
        y = T.(j){1,k}{1}.Mean;  y = y(~isnan(y));
        for q = 1:numel(tauList)
            tau = tauList(q);
            d = y(1+tau:end) - y(1:end-tau);
            S(k,q) = mean(d.^3) / std(d)^3;
            e = floor(numel(d)/nBlocks);
            bm = arrayfun(@(b) mean(d((b-1)*e+1:b*e).^3), 1:nBlocks);
            Z(k,q) = mean(bm) / (std(bm)/sqrt(nBlocks));
        end
    end
    R.(names{j}) = struct('S', S, 'Z', Z);
end

c = names;
for q = 1:numel(tauList)
    zF = R.(c{1}).Z(:,q);  zL = R.(c{2}).Z(:,q);
    fprintf('tau=%d | %s: mediana|z| %.2f, frac |z|>2: %.2f | %s: mediana|z| %.2f, frac |z|>2: %.2f | p=%.3g\n', ...
        tauList(q), c{1}, median(abs(zF)), mean(abs(zF)>2), ...
        c{2}, median(abs(zL)), mean(abs(zL)>2), ranksum(abs(zF), abs(zL)));
end
end