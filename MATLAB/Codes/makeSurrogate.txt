function dataS = makeSurrogate(data, method)
if nargin < 2, method = 'iaaft'; end
dataS = centerData(data, 'linear');
T = dataS.Anisotropy;
for j = 1:width(T)
    for k = 1:width(T.(j))
        t = T.(j){1,k}{1};
        y = t.Mean - mean(t.Mean, 'omitnan');
        y = y(~isnan(y));
        switch method
            case 'ar1',   z = ar1sur(y);
            case 'iaaft', z = iaaft(y, 50);
        end
        t.Mean = z;
        T.(j){1,k}{1} = t;
    end
end
dataS.Anisotropy = T;
end

function z = ar1sur(y)
N = numel(y);
phi = sum(y(1:end-1).*y(2:end)) / sum(y.^2);
e = std(y) * sqrt(1 - phi^2) * randn(N, 1);
z = zeros(N, 1);  z(1) = y(1);
for n = 2:N, z(n) = phi*z(n-1) + e(n); end
end

function z = iaaft(y, nIter)
y = y(:);  N = numel(y);
ys = sort(y);
Y  = abs(fft(y));
z  = y(randperm(N));
for it = 1:nIter
    Z = fft(z);
    z = real(ifft(Y .* exp(1i*angle(Z))));
    [~, idx] = sort(z);
    zr = zeros(N, 1);  zr(idx) = ys;
    z = zr;
end
end