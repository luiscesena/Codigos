function surr = iaaft_surrogate(x, nIter)
% Genera un sustituto IAAFT de la serie x.
% Conserva la distribucion de valores y (aproximadamente) el espectro.
% nIter: numero de iteraciones (default 50).

if nargin < 2, nIter = 50; end
x = x(:);
n = numel(x);

% Ordenar valores originales para la reasignacion por rango
xSorted = sort(x);

% Empezar con una permutacion aleatoria
surr = x(randperm(n));

for it = 1:nIter
    % FFT de la iteracion actual
    X = fft(surr);

    % Sustituir amplitudes por las de la serie original, conservar fases
    Xorig = fft(x);
    X(2:end-1) = abs(Xorig(2:end-1)) .* exp(1i * angle(X(2:end-1)));

    % FFT inversa
    y = real(ifft(X));

    % Reasignar valores por rango a los valores ordenados originales
    [~, idx] = sort(y);
    surr = zeros(n, 1);
    surr(idx) = xSorted;
end
end