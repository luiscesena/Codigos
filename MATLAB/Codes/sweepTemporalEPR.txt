function results = sweepTemporalEPR(data, KList, nBinsList, binMode, nBoot, useSurrogates, nSurr, dt, overlap, minPts)
% Barrido de numero de ventanas (K) y numero de bins para el EPR temporal.
% data: usar datos centrados, p. ej. centerData(data,'linear').
% KList: ventanas independientes por serie (WinSize = floor(N/K)).
% nBinsList: numero de bins por ventana.
% binMode: 'fixed' (rejilla comun) o 'quantile' (igual ocupacion por ventana).
% nBoot: replicates bootstrap. useSurrogates: true para anadir IAAFT.
% nSurr: sustitutos IAAFT por celula. dt: segundos. overlap: % de solape.
% minPts: minimo de puntos por bin para estimar a y D.

if nargin<2  || isempty(KList),         KList = [2 3 4 5 6 8 10]; end
if nargin<3  || isempty(nBinsList),     nBinsList = [4 5 6 8 10 12 15]; end
if nargin<4  || isempty(binMode),       binMode = 'fixed'; end
if nargin<5  || isempty(nBoot),         nBoot = 500; end
if nargin<6  || isempty(useSurrogates), useSurrogates = false; end
if nargin<7  || isempty(nSurr),         nSurr = 5; end
if nargin<8  || isempty(dt),            dt = 0.070; end
if nargin<9  || isempty(overlap),       overlap = 50; end
if nargin<10 || isempty(minPts),        minPts = 5; end

conds = {'Fixed','Living'};
nC = 2; nK = numel(KList); nB = numel(nBinsList);

% --- Series y rejilla comun ---
ser = cell(1,nC); allMeans = [];
for c = 1:nC
    T = data.Anisotropy.(conds{c});
    names = T.Properties.VariableNames;
    ser{c} = cell(1,numel(names));
    for k = 1:numel(names)
        y = T.(names{k}){:}.Mean; y = y(:); y = y(isfinite(y));
        ser{c}{k} = y;
        allMeans = [allMeans; y];
    end
end
xLo = quantile(allMeans,0.05); xHi = quantile(allMeans,0.95);

% --- Sustitutos IAAFT (se generan una sola vez) ---
surr = cell(1,nC);
if useSurrogates
    for c = 1:nC
        surr{c} = cell(1,numel(ser{c}));
        for k = 1:numel(ser{c})
            surr{c}{k} = cell(1,nSurr);
            for s = 1:nSurr
                surr{c}{k}{s} = iaaft_surrogate(ser{c}{k});
            end
        end
    end
end

EPRmed = nan(nK,nB,nC); excess = nan(nK,nB,nC);
frac = nan(nK,nB); pts = nan(nK,nB); nWin = nan(nK,1);
ratio = nan(nK,nB); lo = nan(nK,nB); hi = nan(nK,nB);
Nmed = median(cellfun(@numel,[ser{1} ser{2}]));

for ik = 1:nK
    WS = floor(Nmed/KList(ik));
    st = max(1, round(WS*(1-overlap/100)));
    nWin(ik) = floor((Nmed-WS)/st) + 1;

    for ib = 1:nB
        nBins = nBinsList(ib);
        edgesFixed = linspace(xLo,xHi,nBins+1);
        perCell = cell(1,nC); fr = []; pp = [];

        for c = 1:nC
            nCell = numel(ser{c});
            perCell{c} = nan(nCell,1);
            for k = 1:nCell
                y = ser{c}{k};
                WSk = floor(numel(y)/KList(ik));
                stk = max(1, round(WSk*(1-overlap/100)));
                [e,f,p] = eprWindowed(y,WSk,stk,nBins,edgesFixed,binMode,dt,minPts);
                perCell{c}(k) = mean(e,'omitnan');
                fr = [fr; f]; pp = [pp; p]; %#ok<AGROW>
            end
            EPRmed(ik,ib,c) = median(perCell{c},'omitnan');
        end
        frac(ik,ib) = mean(fr,'omitnan');
        pts(ik,ib)  = median(pp,'omitnan');

        [ratio(ik,ib),lo(ik,ib),hi(ik,ib)] = bootstrap_ratio( ...
            perCell{1}(~isnan(perCell{1})), perCell{2}(~isnan(perCell{2})), nBoot);

        if useSurrogates
            for c = 1:nC
                nCell = numel(ser{c});
                sm = nan(nSurr,1);
                for s = 1:nSurr
                    v = nan(nCell,1);
                    for k = 1:nCell
                        y = surr{c}{k}{s};
                        WSk = floor(numel(y)/KList(ik));
                        stk = max(1, round(WSk*(1-overlap/100)));
                        e = eprWindowed(y,WSk,stk,nBins,edgesFixed,binMode,dt,minPts);
                        v(k) = mean(e,'omitnan');
                    end
                    sm(s) = median(v,'omitnan');
                end
                excess(ik,ib,c) = EPRmed(ik,ib,c) / median(sm,'omitnan');
            end
        end
    end
end

% --- Graficas ---
yl = arrayfun(@(i) sprintf('K=%d (%d v.)',KList(i),nWin(i)),1:nK,'UniformOutput',false);
figure('Name','Barrido temporal: ventanas x bins','Color','w');

subplot(2,3,1); imagesc(log10(EPRmed(:,:,1))); fmtAx('log10 EPR Fixed',nBinsList,yl);
subplot(2,3,2); imagesc(log10(EPRmed(:,:,2))); fmtAx('log10 EPR Living',nBinsList,yl);

subplot(2,3,3); imagesc(ratio); set(gca,'CLim',[0 3]);
for ik = 1:nK
    for ib = 1:nB
        txt = sprintf('%.2f',ratio(ik,ib));
        if lo(ik,ib) > 1 || hi(ik,ib) < 1, txt = [txt '*']; end
        text(ib,ik,txt,'HorizontalAlignment','center','FontSize',8);
    end
end
fmtAx('Living/Fixed (* = IC excluye 1)',nBinsList,yl);

subplot(2,3,4); imagesc(100*frac); fmtAx('% bins interpolados',nBinsList,yl);
subplot(2,3,5); imagesc(pts);      fmtAx('Puntos por bin (mediana)',nBinsList,yl);
if useSurrogates
    subplot(2,3,6); imagesc(mean(excess,3,'omitnan'));
    fmtAx('EPR real / IAAFT (media condiciones)',nBinsList,yl);
end

results = struct('KList',KList,'nBinsList',nBinsList,'nWin',nWin, ...
    'EPRmed',EPRmed,'ratio',ratio,'ratioLo',lo,'ratioHi',hi, ...
    'fracInterp',frac,'ptsPerBin',pts,'excess',excess);
end

function [e,f,p] = eprWindowed(y,WinSize,step,nBins,edgesFixed,binMode,dt,minPts)
N = numel(y);
starts = 1:step:(N-WinSize+1);
nW = numel(starts);
e = nan(nW,1); fw = nan(nW,1); pw = nan(nW,1);
for w = 1:nW
    yw = y(starts(w):starts(w)+WinSize-1);
    if strcmp(binMode,'quantile')
        edges = quantile(yw,linspace(0,1,nBins+1)); edges = edges(:)';
    else
        edges = edgesFixed;
    end
    if any(diff(edges) <= 0), continue; end
    xmid = 0.5*(edges(1:end-1)+edges(2:end));
    dxBins = diff(edges);
    dx = diff(yw); x0 = yw(1:end-1);

    a = nan(1,nBins); D = nan(1,nBins); cnt = zeros(1,nBins);
    for b = 1:nBins
        if b < nBins
            idx = find(x0 >= edges(b) & x0 < edges(b+1));
        else
            idx = find(x0 >= edges(b) & x0 <= edges(b+1));
        end
        cnt(b) = numel(idx);
        if cnt(b) < minPts, continue; end
        dxb = dx(idx);
        a(b) = mean(dxb)/dt;
        D(b) = var(dxb,1)/(2*dt);
    end
    fw(w) = mean(isnan(a)); pw(w) = median(cnt);
    if sum(~isnan(a)) < 2, continue; end

    a = fillmissing(a,'linear','EndValues','nearest');
    D = fillmissing(D,'linear','EndValues','nearest');
    D(D <= 0 | ~isfinite(D)) = eps;

    fk = ksdensity(yw,xmid);
    P = max(fk,1e-8);
    DP = D.*P;
    J = a.*P - gradient(DP,xmid);
    den = D.*P; den(den < 1e-12) = 1e-12;
    e(w) = sum((J.^2./den).*dxBins,'omitnan');
end
f = mean(fw,'omitnan'); p = median(pw,'omitnan');
end

function fmtAx(ttl,nBinsList,yl)
set(gca,'XTick',1:numel(nBinsList), ...
    'XTickLabel',arrayfun(@num2str,nBinsList,'UniformOutput',false), ...
    'YTick',1:numel(yl),'YTickLabel',yl,'YDir','normal');
xlabel('nBins'); ylabel('Ventanas'); title(ttl); colorbar;
end