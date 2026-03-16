function plots(data, varargin)
% PLOTS Genera gráficas SIMPLES + UNA POR CADA CONDICIÓN independiente.
% SIN ajustes lineales. Uso: plots(data); o plots(data, 'Interactive', false);
% ---------------- Parsear opciones ----------------
p = inputParser;
addParameter(p, 'Interactive', true, @islogical);
parse(p, varargin{:});
doInteractive = p.Results.Interactive;
% ---------------- Configuración visual ----------------
cfg.lineWidth       = 2.2;
cfg.markerSizeLine  = 7;
cfg.legendFontSize  = 12;
cfg.minI            = 0.35;
cfg.maxI            = 1.0;
cfg.conditionColors = [ ...
    0.0  0.0  1.0;  % 1: FIXED - azul
    1.0  0.0  0.0;  % 2: LIVE  - rojo
    0.0  0.7  0.7;  % 3: FCCP  - cian
    0.5  0.0  0.5;  % 4: morado
    1.0  0.5  0.0;  % 5: naranja
];
% ---------------- Validaciones ----------------
if ~isstruct(data)
    error('data debe ser estructura con métricas (Anisotropy, MSD).');
end
% ---------------- colMap para columnas X/Y ----------------
metrics = {'Anisotropy', 'MSD'};
colMap = struct();
if doInteractive
    colMap = selectColumnsInteractive(data, metrics);
else
    for mi = 1:numel(metrics)
        metricName = metrics{mi};
        if ~isfield(data, metricName), continue; end
        conditions = fieldnames(data.(metricName));
        for ci = 1:numel(conditions)
            condName = conditions{ci};
            colMap.(metricName).(condName).xcol = 1;
            colMap.(metricName).(condName).ycol = 2;
        end
    end
end
% ---------------- Gráficas ORIGINALES ----------------
plotmetriclines(data, 'Anisotropy', cfg, colMap);
plotmetriclines(data, 'MSD',        cfg, colMap);
plotdualscale(data,  'Anisotropy', cfg, colMap);
plotdualscale(data,  'MSD',        cfg, colMap);
% ---------------- NUEVAS: UNA FIGURA POR CADA CONDICIÓN ----------------
plotConditionIndependent(data, 'Anisotropy', cfg, colMap);
plotConditionIndependent(data, 'MSD',        cfg, colMap);
fprintf('Gráficas generadas: originales + UNA POR CADA CONDICIÓN independiente.\n');
end

% ================= NUEVA FUNCIÓN: UNA POR CONDICIÓN =================
function plotConditionIndependent(data, metricName, cfg, colMap)
if ~isfield(data,metricName), return; end
conditions = fieldnames(data.(metricName));

for k = 1:numel(conditions)
    cond = conditions{k};
    if ~isfield(data.(metricName).(cond),'valores'), continue; end
    
    figure('Name',sprintf('%s - SOLO %s', metricName, cond)); hold on;
    divided = data.(metricName).(cond).valores;
    cellNames = fieldnames(divided); nCells = numel(cellNames);
    if nCells == 0, close(gcf); continue; end
    
    % Color base SOLO para esta condición
    condIdx = min(k, size(cfg.conditionColors,1));
    baseColor = cfg.conditionColors(condIdx,:);
    
    firstPlotted = false;
    for j = 1:nCells
        ct = divided.(cellNames{j});
        if ~istable(ct) || width(ct) < 2, continue; end
        
        % Columnas X/Y
        if isfield(colMap,metricName) && isfield(colMap.(metricName),cond)
            sel = colMap.(metricName).(cond);
            if sel.xcol >= 1 && sel.xcol <= width(ct) && sel.ycol >= 1 && sel.ycol <= width(ct)
                x = toDouble(ct{:,sel.xcol});
                y = toDouble(ct{:,sel.ycol});
            else, continue; end
        else
            x = toDouble(ct{:,1}); y = toDouble(ct{:,2});
        end
        
        valid = ~isnan(x) & ~isnan(y); x = x(valid); y = y(valid);
        if isempty(x) || numel(x) ~= numel(y), continue; end
        
        % Gradiente SOLO dentro de esta condición
        intensity = cfg.minI + (cfg.maxI - cfg.minI) * (j-1)/(nCells-1);
        color = intensity * baseColor + (1-intensity) * [1 1 1];
        
        if ~firstPlotted
            plot(x, y, '-o', 'Color', color, 'LineWidth', cfg.lineWidth, ...
                 'MarkerSize', cfg.markerSizeLine, 'MarkerFaceColor', color, ...
                 'MarkerEdgeColor', 'none', 'DisplayName', sprintf('Célula %d', j));
            firstPlotted = true;
        else
            plot(x, y, '-o', 'Color', color, 'LineWidth', cfg.lineWidth, ...
                 'MarkerSize', cfg.markerSizeLine, 'MarkerFaceColor', color, ...
                 'MarkerEdgeColor', 'none', 'HandleVisibility', 'off');
        end
    end
    
    title(sprintf('%s - SOLO %s (n=%d)', metricName, cond, nCells));
    xlabel('n'); ylabel(metricName);
    legend('show', 'Location', 'best'); grid on; hold off;
end
end
% ================= FUNCIONES AUXILIARES (sin cambios) =================
% [Aquí van todas las funciones originales: selectColumnsInteractive, toDouble, plotmetriclines, plotdualscale]
% Copia el resto del código original desde aquí...
% ================= FUNCIONES AUXILIARES =================
function colMap = selectColumnsInteractive(data, metrics)
colMap = struct();
for mi = 1:numel(metrics)
metricName = metrics{mi};
if ~isfield(data, metricName), continue; end
conditions = fieldnames(data.(metricName));
for ci = 1:numel(conditions)
condName = conditions{ci};
valores = data.(metricName).(condName);
if isfield(valores,'valores'), valores = valores.valores; end
divided = valores;
cellNames = fieldnames(divided);
if isempty(cellNames), continue; end

vars = {};
for k = 1:numel(cellNames)
ct = divided.(cellNames{k});
if istable(ct) && ~isempty(ct.Properties.VariableNames)
vars = ct.Properties.VariableNames;
break;
end
end
if isempty(vars)
ct = divided.(cellNames{1});
if istable(ct)
ncol = width(ct);
vars = arrayfun(@(x)sprintf('col%d',x),1:ncol,'UniformOutput',false);
else, continue; end
end

fprintf('\n%s - %s\n',metricName,condName);
for v=1:numel(vars), fprintf(' %2d: %s\n',v,vars{v}); end

[selX,okX] = listdlg('PromptString',sprintf('Columna X para %s-%s',metricName,condName),...
'SelectionMode','single','ListString',vars,'ListSize',[300 300]);
if ~okX, selX=1; fprintf('X=%d defecto.\n',selX); end

[selY,okY] = listdlg('PromptString',sprintf('Columna Y para %s-%s',metricName,condName),...
'SelectionMode','single','ListString',vars,'ListSize',[300 300]);
if ~okY, selY=min(2,numel(vars)); fprintf('Y=%d defecto.\n',selY); end

if ~isfield(colMap,metricName), colMap.(metricName)=struct(); end
colMap.(metricName).(condName).xcol=selX;
colMap.(metricName).(condName).ycol=selY;
fprintf('- X=%d(%s) Y=%d(%s)\n',selX,vars{selX},selY,vars{selY});
end
end
fprintf('\nSelección completada.\n');
end
function out = toDouble(raw)
if isnumeric(raw), out=double(raw(:)); return; end
if iscell(raw)
if all(cellfun(@(z)isnumeric(z)&&isscalar(z),raw))
try, out=cell2mat(raw(:)); return; catch, end
end
out=str2double(string(raw(:))); return;
end
if isstring(raw)||ischar(raw), out=str2double(string(raw(:))); return; end
try, out=double(raw(:)); catch, out=NaN(numel(raw),1); end
end
function plotmetriclines(data, metricName, cfg, colMap)
if ~isfield(data,metricName), return; end
conditions=fieldnames(data.(metricName));
figure('Name',[metricName ' - Líneas por condición']); hold on;
for k=1:numel(conditions)
cond=conditions{k};
if ~isfield(data.(metricName).(cond),'valores'), continue; end
divided=data.(metricName).(cond).valores;
cellNames=fieldnames(divided); nCells=numel(cellNames);
if nCells==0, continue; end
legendName=sprintf('%s (n=%d)',cond,nCells);

condIdx=k;
baseColor=cfg.conditionColors(min(condIdx,size(cfg.conditionColors,1)),:);
firstPlotted=false;

for j=1:nCells
ct=divided.(cellNames{j});
if ~istable(ct)||width(ct)<2, continue; end

if isfield(colMap,metricName)&&isfield(colMap.(metricName),cond)
sel=colMap.(metricName).(cond);
if sel.xcol>=1&&sel.xcol<=width(ct)&&sel.ycol>=1&&sel.ycol<=width(ct)
x=toDouble(ct{:,sel.xcol});
y=toDouble(ct{:,sel.ycol});
else, continue; end
else
x=toDouble(ct{:,1}); y=toDouble(ct{:,2});
end

valid=~isnan(x)&~isnan(y); x=x(valid); y=y(valid);
if isempty(x)||isempty(y)||numel(x)~=numel(y), continue; end

intensity=cfg.minI+(cfg.maxI-cfg.minI)*(j-1)/(nCells-1);
color=intensity*baseColor+(1-intensity)*[1 1 1];

if ~firstPlotted
plot(x,y,'-o','Color',color,'LineWidth',cfg.lineWidth,'MarkerSize',cfg.markerSizeLine,...
'MarkerFaceColor',color,'MarkerEdgeColor','none','DisplayName',legendName);
firstPlotted=true;
else
plot(x,y,'-o','Color',color,'LineWidth',cfg.lineWidth,'MarkerSize',cfg.markerSizeLine,...
'MarkerFaceColor',color,'MarkerEdgeColor','none','HandleVisibility','off');
end
end
end
title(metricName); xlabel('n'); ylabel(metricName);
legend('show','Location','best'); grid on; hold off;
end
function plotdualscale(data, metricName, cfg, colMap)
if ~isfield(data,metricName), return; end
conds=fieldnames(data.(metricName));
if numel(conds)<2, return; end
condLeft=conds{1}; condRight=conds{2};
figure('Name',[metricName ' - Dual Scale']); clf;
yyaxis left; hold on; hL=[];
if isfield(data.(metricName),condLeft)&&isfield(data.(metricName).(condLeft),'valores')
divided=data.(metricName).(condLeft).valores;
cellNames=fieldnames(divided); nCells=numel(cellNames);
if nCells>0
legendLeftName=sprintf('%s (n=%d)',condLeft,nCells);
for j=1:nCells
ct=divided.(cellNames{j});
if ~istable(ct)||width(ct)<2, continue; end
if isfield(colMap,metricName)&&isfield(colMap.(metricName),condLeft)
sel=colMap.(metricName).(condLeft);
if sel.xcol>=1&&sel.xcol<=width(ct)&&sel.ycol>=1&&sel.ycol<=width(ct)
x=toDouble(ct{:,sel.xcol}); y=toDouble(ct{:,sel.ycol});
else, continue; end
else
x=toDouble(ct{:,1}); y=toDouble(ct{:,2});
end
valid=~isnan(x)&~isnan(y); x=x(valid); y=y(valid);
if isempty(x)||isempty(y)||numel(x)~=numel(y), continue; end

intensity=cfg.minI+(cfg.maxI-cfg.minI)*(j-1)/(nCells-1);
color=intensity*cfg.conditionColors(1,:)+(1-intensity)*[1 1 1];

if isempty(hL)
hL=plot(x,y,'-o','Color',color,'LineWidth',cfg.lineWidth,'MarkerSize',cfg.markerSizeLine,...
'MarkerFaceColor',color,'MarkerEdgeColor','none','DisplayName',legendLeftName);
else
plot(x,y,'-o','Color',color,'LineWidth',cfg.lineWidth,'MarkerSize',cfg.markerSizeLine,...
'MarkerFaceColor',color,'MarkerEdgeColor','none','HandleVisibility','off');
end
end
end
end
ylabel(condLeft);
yyaxis right; hold on; hR=[];
if isfield(data.(metricName),condRight)&&isfield(data.(metricName).(condRight),'valores')
divided=data.(metricName).(condRight).valores;
cellNames=fieldnames(divided); nCells=numel(cellNames);
if nCells>0
legendRightName=sprintf('%s (n=%d)',condRight,nCells);
for j=1:nCells
ct=divided.(cellNames{j});
if ~istable(ct)||width(ct)<2, continue; end
if isfield(colMap,metricName)&&isfield(colMap.(metricName),condRight)
sel=colMap.(metricName).(condRight);
if sel.xcol>=1&&sel.xcol<=width(ct)&&sel.ycol>=1&&sel.ycol<=width(ct)
x=toDouble(ct{:,sel.xcol}); y=toDouble(ct{:,sel.ycol});
else, continue; end
else
x=toDouble(ct{:,1}); y=toDouble(ct{:,2});
end
valid=~isnan(x)&~isnan(y); x=x(valid); y=y(valid);
if isempty(x)||isempty(y)||numel(x)~=numel(y), continue; end

intensity=cfg.minI+(cfg.maxI-cfg.minI)*(j-1)/(nCells-1);
idxR=min(2,size(cfg.conditionColors,1));
color=intensity*cfg.conditionColors(idxR,:)+(1-intensity)*[1 1 1];

if isempty(hR)
hR=plot(x,y,'-o','Color',color,'LineWidth',cfg.lineWidth,'MarkerSize',cfg.markerSizeLine,...
'MarkerFaceColor',color,'MarkerEdgeColor','none','DisplayName',legendRightName);
else
plot(x,y,'-o','Color',color,'LineWidth',cfg.lineWidth,'MarkerSize',cfg.markerSizeLine,...
'MarkerFaceColor',color,'MarkerEdgeColor','none','HandleVisibility','off');
end
end
end
end
ylabel(condRight);
xlabel('n');
title(sprintf('%s - %s (left) vs %s (right)',metricName,condLeft,condRight));
grid on;
legHandles=[]; legNames={};
if ~isempty(hL), legHandles(end+1)=hL; legNames{end+1}=get(hL,'DisplayName'); end
if ~isempty(hR), legHandles(end+1)=hR; legNames{end+1}=get(hR,'DisplayName'); end
if ~isempty(legHandles)
ax=gca; pos=ax.Position; ax.Position=[pos(1) pos(2) pos(3)*0.72 pos(4)];
legend(legHandles,legNames,'Location','eastoutside');
end
hold off;
end