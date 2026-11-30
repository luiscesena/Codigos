function [ratioMed, ratioLo, ratioHi] = bootstrap_ratio(eprFixed, eprLiving, nBoot, ciLevel)
% Bootstrap del cociente de medianas Living/Fixed.
% eprFixed, eprLiving: vectores de EPR por celula de cada condicion.
% nBoot: numero de replicates (default 1000).
% ciLevel: nivel del IC (default 0.95).
% Retorna ratioMed (cociente de medianas observado), ratioLo y ratioHi (IC).

if nargin < 3, nBoot = 1000; end
if nargin < 4, ciLevel = 0.95; end

eprFixed = eprFixed(:); eprLiving = eprLiving(:);
nF = numel(eprFixed); nL = numel(eprLiving);

ratioMed = median(eprLiving) / median(eprFixed);

r = nan(nBoot, 1);
for b = 1:nBoot
    mF = median(eprFixed(randi(nF, nF, 1)));
    mL = median(eprLiving(randi(nL, nL, 1)));
    r(b) = mL / mF;
end

alpha = 1 - ciLevel;
ratioLo = quantile(r, alpha/2);
ratioHi = quantile(r, 1 - alpha/2);
end