function T = fit_and_plot(data, varargin)
% FIT_AND_PLOT Ajusta y grafica datos por métrica/condición/célula.
% Versión MSD combinada para TODAS las condiciones presentes en data.(MSD),
% con tabla de parámetros (ecuación del fit, R² y CI%) para cada célula.

% ---------------- Parsear opciones ----------------
p = inputParser;
addParameter(p, 'Interactive',  true,  @islogical);
addParameter(p, 'ExportCSV',    true,  @islogical);
addParameter(p, 'CSVfile',      '',    @ischar);
addParameter(p, 'SaveFitObjects', false, @islogical);
addParameter(p, 'CIpercent',    95,    @(x) isnumeric(x) && isscalar(x) && x>=0 && x<=100);

if isempty(varargin)
    parse(p);
else
    parse(p, varargin{:});
end

doInteractive   = p.Results.Interactive;
doExport        = p.Results.ExportCSV;
csvFile         = p.Results.CSVfile;
saveFitObjects  = p.Results.SaveFitObjects;
CIpercent       = p.Results.CIpercent;

% Convertir CIpercent a alpha para confint
alphaCI = 1 - CIpercent/100;

% ---------------- Configuración visual y parámetros ----------------
cfg.markerSize      = 36;
cfg.markerAlpha     = 0.9;
cfg.fitLineWidth    = 1.8;
cfg.xDensePoints    = 200;
cfg.minI            = 0.35;
cfg.maxI            = 1.0;
cfg.lineWidth       = 2.2;
cfg.markerSizeLine  = 7;
cfg.legendFontSize  = 12;
cfg.tableColWidth   = {100, 140, 220, 80};

% Paleta de colores y formas por condición (se indexa por orden de fieldnames)
cfg.conditionColors = [ ...
    0.0  0.0  1.0;  % 1: FIXED - azul
    1.0  0.0  0.0;  % 2: LIVE  - rojo
    0.0  0.7  0.7;  % 3: FCCP  - cian
    0.5  0.0  0.5;  % 4: extra - morado
    1.0  0.5  0.0;  % 5: extra - naranja
];
cfg.markerShapes = {'o','s','^','d','v','p'};

% ---------------- Validaciones básicas ----------------
if ~isstruct(data)
    error('La entrada data debe ser una estructura con las métricas esperadas.');
end

% ---------------- Métricas y colMap ----------------
metrics = {'Anisotropy','MSD'};
colMap  = struct();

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

% ---------------- Preasignar allFits ----------------
allFits   = struct([]);
entryIdx  = 0;
for mi = 1:numel(metrics)
    metricName = metrics{mi};
    if ~isfield(data, metricName), continue; end
    conds = fieldnames(data.(metricName));
    for k = 1:numel(conds)
        condName = conds{k};
        if isfield(data.(metricName).(condName), 'valores')
            entryIdx = entryIdx + numel(fieldnames(data.(metricName).(condName).valores));
        end
    end
end
entryIdx = 0; % lo recalcularemos al ir llenando

% ---------------- Figuras previas (como en original) ----------------
plotmetriclines(data, 'Anisotropy', cfg, colMap);
plotmetriclines(data, 'MSD',        cfg, colMap);
plotdualscale(data,  'Anisotropy', cfg, colMap);
plotdualscale(data,  'MSD',        cfg, colMap);

% ---------------- Ajuste lineal por célula, MSD combinado dinámico ----------------
allFits = struct([]);

for mi = 1:numel(metrics)
    metricName = metrics{mi};
    if ~isfield(data, metricName), continue; end

    % Condiciones dinámicas según campos en data.(metricName)
    allConditions = fieldnames(data.(metricName));

    % Figura combinada solo para MSD
    if strcmp(metricName, 'MSD')
        figMSD = figure('Name','MSD - Todas condiciones combinadas', ...
                        'Units','normalized','Position',[0.15 0.15 0.7 0.7]);
        axMSD = axes('Parent', figMSD, 'Position',[0.06 0.10 0.60 0.82]);
        hold(axMSD,'on'); grid(axMSD,'on');
        title(axMSD,'MSD - Todas las condiciones - todos los fits','Interpreter','none');
        xlabel(axMSD,'n'); ylabel(axMSD,'MSD');
        msdTableRows = {'Condition','Cell','Equation','R2','CI%'}; % cabecera
        repHandles = []; repNames = {};
    end

    for ci = 1:numel(allConditions)
        condName = allConditions{ci};

        if ~isfield(data.(metricName), condName) || ...
           ~isfield(data.(metricName).(condName),'valores')
            fprintf('No hay datos para %s.%s — se salta.\n', metricName, condName);
            continue;
        end

        divided   = data.(metricName).(condName).valores;
        cellNames = fieldnames(divided);
        nCells    = numel(cellNames);
        if nCells == 0, continue; end

        if strcmp(metricName,'MSD')
            ax   = axMSD;
            hFig = figMSD;
        else
            figTitle = sprintf('%s - %s', metricName, condName);
            hFig = figure('Name',figTitle,'Units','normalized','Position',[0.2 0.2 0.6 0.6]);
            ax   = axes('Parent',hFig,'Position',[0.06 0.10 0.60 0.82]);
            hold(ax,'on'); grid(ax,'on');
            title(ax,figTitle,'Interpreter','none');
            xlabel(ax,'n'); ylabel(ax,metricName);
        end

        % Color y forma de marcador por índice de condición
        condIdx = ci;
        if condIdx > size(cfg.conditionColors,1)
            baseColor = [1 0 1]; % magenta fallback
        else
            baseColor = cfg.conditionColors(condIdx,:);
        end
        if condIdx > numel(cfg.markerShapes)
            markerShape = 'p';
        else
            markerShape = cfg.markerShapes{condIdx};
        end

        tableRows = {'Cell','Equation','R2','CI%'}; % cabecera

        for j = 1:nCells
            cellField = cellNames{j};
            ct = divided.(cellField);
            if ~istable(ct) || width(ct) < 2
                warning('Skipping %s %s: not a table or too few columns',condName,cellField);
                continue;
            end

            % colMap
            if ~isfield(colMap, metricName) || ~isfield(colMap.(metricName),condName)
                warning('No colMap para %s.%s — skipping %s',metricName,condName,cellField);
                continue;
            end
            sel = colMap.(metricName).(condName);
            if ~isnumeric(sel.xcol) || ~isnumeric(sel.ycol) || ...
               sel.xcol<1 || sel.ycol<1 || sel.xcol>width(ct) || sel.ycol>width(ct)
                warning('Column indices out of range para %s.%s cell %s',metricName,condName,cellField);
                continue;
            end

            xraw = ct{:,sel.xcol};
            yraw = ct{:,sel.ycol};
            x = toDouble(xraw);
            y = toDouble(yraw);
            valid = ~isnan(x) & ~isnan(y);
            x = x(valid); y = y(valid);
            if numel(x) < 3
                fprintf('Skipping %s %s: insufficient valid points (%d)\n',condName,cellField,numel(x));
                continue;
            end

            % Eliminar segundo punto en LIVE si se desea
            x2 = x; y2 = y;
            if strcmp(condName,'LIVE')
                if numel(x2) >= 4
                    x2(2) = []; y2(2) = [];
                else
                    warning('LIVE not enough points to remove second point safely para %s (%d). Skipping.',cellField,numel(x));
                    continue;
                end
            end

            % Color por célula (variación de intensidad)
            if nCells == 1
                intensity = cfg.maxI;
            else
                intensity = cfg.minI + (cfg.maxI - cfg.minI) * (j-1)/(nCells-1);
            end
            pointColor = intensity * baseColor + (1-intensity)*[1 1 1];

            % Puntos
            scatter(ax,x2,y2,cfg.markerSize,'MarkerFaceColor',pointColor, ...
                    'MarkerEdgeColor','none','MarkerFaceAlpha',cfg.markerAlpha, ...
                    'Marker',markerShape,'HandleVisibility','off');

            % Fit lineal
            try
                fitresult = fit(x2,y2,'poly1');
            catch ME
                warning('Fit failed for %s %s: %s',metricName,cellField,ME.message);
                continue;
            end

            if isprop(fitresult,'p1') && isprop(fitresult,'p2')
                a = fitresult.p1; b = fitresult.p2;
            else
                p = polyfit(x2,y2,1); a = p(1); b = p(2);
            end

            yfit = feval(fitresult,x2);
            R2   = 1 - sum((y2 - yfit).^2)/sum((y2 - mean(y2)).^2);

            % CI
            try
                ci = confint(fitresult,alphaCI);
            catch
                try
                    ci = confint(fitresult);
                catch
                    ci = NaN(2,2);
                end
            end
            cilower = ci(1,:);
            ciupper = ci(2,:);
            ciPercentStr = sprintf('%g',CIpercent);

            % Guardar en allFits
            entryIdx = entryIdx + 1;
            allFits(entryIdx).metric    = metricName;
            allFits(entryIdx).condition = condName;
            allFits(entryIdx).cell      = cellField;
            allFits(entryIdx).a         = a;
            allFits(entryIdx).b         = b;
            allFits(entryIdx).R2        = R2;
            allFits(entryIdx).cilower   = cilower;
            allFits(entryIdx).ciupper   = ciupper;
            if saveFitObjects
                allFits(entryIdx).fitobject = fitresult;
            else
                allFits(entryIdx).fitobject = [];
            end

            % Curva ajustada
            xq = linspace(min(x2),max(x2),cfg.xDensePoints);
            yq = a*xq + b;
            plot(ax,xq,yq,'-','Color',pointColor,'LineWidth',cfg.fitLineWidth,'HandleVisibility','off');

            eqStr = sprintf('y = %.3g*x + %.3g',a,b);
            r2Str = sprintf('%.4f',R2);
            tableRows(end+1,:) = {cellField, eqStr, r2Str, ciPercentStr};

            if strcmp(metricName,'MSD')
                msdTableRows(end+1,:) = {condName, cellField, eqStr, r2Str, ciPercentStr};
            end
        end

        % Tabla local (solo para métricas != MSD)
        if ~strcmp(metricName,'MSD')
            tablePos = [0.70 0.08 0.26 0.84];
            if size(tableRows,1) <= 1
                tableData = {'No fits available','','',''};
                colNames  = {'Cell','Equation','R2','CI%'};
            else
                tableData = tableRows(2:end,:);
                colNames  = tableRows(1,:);
            end
            try
                uitable('Parent',hFig,'Data',tableData,'ColumnName',colNames, ...
                        'Units','normalized','Position',tablePos, ...
                        'ColumnWidth',cfg.tableColWidth,'FontSize',10);
            catch
                txtLines = cell(size(tableData,1),1);
                for r = 1:size(tableData,1)
                    txtLines{r} = sprintf('%s | R2:%s | CI:%s', ...
                        tableData{r,1}, tableData{r,3}, tableData{r,4});
                end
                annotation('textbox',tablePos,'String',txtLines,'Interpreter','none', ...
                           'FitBoxToText','off','FontSize',9,'EdgeColor','none');
            end
            hold(ax,'off');
        end

        % Handle representativo para leyenda (MSD)
        if strcmp(metricName,'MSD')
            hRep = plot(axMSD,NaN,NaN,['-' markerShape], ...
                        'Color',baseColor,'LineWidth',cfg.fitLineWidth, ...
                        'MarkerFaceColor',baseColor,'MarkerEdgeColor','none', ...
                        'DisplayName',condName,'HandleVisibility','on');
            repHandles(end+1) = hRep;
            repNames{end+1}   = condName;
        end
    end

    % Leyenda y tabla combinada para MSD
    if strcmp(metricName,'MSD')
        pos = get(axMSD,'Position');
        set(axMSD,'Position',[pos(1) pos(2) pos(3)*0.75 pos(4)]);

        lg = legend(axMSD,repHandles,repNames,'Location','eastoutside','Interpreter','none');
        lg.FontSize   = cfg.legendFontSize;
        lg.Box        = 'off';
        lg.TextColor  = [0 0 0];
        lg.Color      = [1 1 1];
        lg.EdgeColor  = [0.8 0.8 0.8];
        try, lg.AutoUpdate = 'off'; end

        arrayfun(@(h)set(h,'XData',NaN,'YData',NaN),repHandles);

        if size(msdTableRows,1) > 1
            uitable('Parent',figMSD,'Data',msdTableRows(2:end,:), ...
                    'ColumnName',msdTableRows(1,:), ...
                    'Units','normalized','Position',[0.70 0.08 0.26 0.75], ...
                    'ColumnWidth',cfg.tableColWidth,'FontSize',10);
        end
        hold(axMSD,'off');
    end
end

% ---------------- Exportar resultados a CSV ----------------
if ~isempty(allFits)
    T = struct2table(allFits);
else
    T = table();
    warning('No se obtuvieron ajustes; T vacío.');
end

if doExport && ~isempty(T)
    if ~isempty(csvFile)
        try
            writetable(T,csvFile);
            fprintf('CSV guardado en %s\n',csvFile);
        catch ME
            warning('No se pudo escribir CSV en %s: %s',csvFile,ME.message);
        end
    else
        [fname,fpath] = uiputfile('*.csv','Guardar resultados de ajuste como CSV');
        if isequal(fname,0) || isequal(fpath,0)
            fprintf('Guardado cancelado por el usuario.\n');
        else
            fullFileName = fullfile(fpath,fname);
            try
                writetable(T,fullFileName);
                fprintf('Resultados exportados correctamente a %s\n',fullFileName);
            catch ME
                warning('No se pudo escribir el archivo CSV: %s',ME.message);
            end
        end
    end
end
end

% ================= FUNCIONES LOCALES =================

function colMap = selectColumnsInteractive(data, metrics)
colMap = struct();
for mi = 1:numel(metrics)
    metricName = metrics{mi};
    if ~isfield(data,metricName), continue; end
    conditions = fieldnames(data.(metricName));
    for ci = 1:numel(conditions)
        condName = conditions{ci};
        valores = data.(metricName).(condName);
        if isfield(valores,'valores'), valores = valores.valores; end
        divided   = valores;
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
            else
                continue;
            end
        end

        fprintf('\n%s - %s\n',metricName,condName);
        for v = 1:numel(vars), fprintf(' %2d: %s\n',v,vars{v}); end

        [selX,okX] = listdlg('PromptString',sprintf('Selecciona la columna X para %s - %s',metricName,condName), ...
                             'SelectionMode','single','ListString',vars,'ListSize',[300 300]);
        if ~okX, selX = 1; fprintf('Selección cancelada, X=columna %d por defecto.\n',selX); end

        [selY,okY] = listdlg('PromptString',sprintf('Selecciona la columna Y para %s - %s',metricName,condName), ...
                             'SelectionMode','single','ListString',vars,'ListSize',[300 300]);
        if ~okY, selY = min(2,numel(vars)); fprintf('Selección cancelada, Y=columna %d por defecto.\n',selY); end

        if ~isfield(colMap,metricName), colMap.(metricName) = struct(); end
        colMap.(metricName).(condName).xcol = selX;
        colMap.(metricName).(condName).ycol = selY;

        fprintf('- %s - %s: X=%d (%s) Y=%d (%s)\n',metricName,condName,selX,vars{selX},selY,vars{selY});
    end
end
fprintf('\nSelección completada. Usar colMap para extraer columnas.\n');
end

function out = toDouble(raw)
if isnumeric(raw), out = double(raw(:)); return; end
if iscell(raw)
    if all(cellfun(@(z)isnumeric(z)&&isscalar(z),raw))
        try, out = cell2mat(raw(:)); return; catch, end
    end
    out = str2double(string(raw(:))); return;
end
if isstring(raw) || ischar(raw), out = str2double(string(raw(:))); return; end
try, out = double(raw(:)); catch, out = NaN(numel(raw),1); end
end

function plotmetriclines(data, metricName, cfg, colMap)
if ~isfield(data,metricName), return; end
conditions = fieldnames(data.(metricName));
figure('Name',metricName); hold on;
for k = 1:numel(conditions)
    cond = conditions{k};
    if ~isfield(data.(metricName).(cond),'valores'), continue; end
    divided = data.(metricName).(cond).valores;
    cellNames = fieldnames(divided); nCells = numel(cellNames);
    if nCells==0, continue; end
    legendName = sprintf('%s (n=%d)',cond,nCells);

    condIdx = k;
    if condIdx>size(cfg.conditionColors,1), baseColor=[1 0 1];
    else, baseColor = cfg.conditionColors(condIdx,:); end

    firstPlotted = false;
    for j = 1:nCells
        ct = divided.(cellNames{j});
        if ~istable(ct) || width(ct)<2, continue; end
        if isfield(colMap,metricName) && isfield(colMap.(metricName),cond)
            sel = colMap.(metricName).(cond);
            if sel.xcol<1 || sel.xcol>width(ct) || sel.ycol<1 || sel.ycol>width(ct)
                continue;
            end
            x = toDouble(ct{:,sel.xcol});
            y = toDouble(ct{:,sel.ycol});
        else
            x = toDouble(ct{:,1});
            y = toDouble(ct{:,2});
        end
        valid = ~isnan(x) & ~isnan(y); x=x(valid); y=y(valid);
        if isempty(x) || isempty(y) || numel(x)~=numel(y), continue; end

        if nCells==1, intensity = cfg.maxI;
        else, intensity = cfg.minI + (cfg.maxI-cfg.minI)*(j-1)/(nCells-1); end
        color = intensity*baseColor + (1-intensity)*[1 1 1];

        if ~firstPlotted
            plot(x,y,'-o','Color',color,'LineWidth',cfg.lineWidth,'MarkerSize',cfg.markerSizeLine, ...
                 'MarkerFaceColor',color,'MarkerEdgeColor','none','DisplayName',legendName);
            firstPlotted = true;
        else
            plot(x,y,'-o','Color',color,'LineWidth',cfg.lineWidth,'MarkerSize',cfg.markerSizeLine, ...
                 'MarkerFaceColor',color,'MarkerEdgeColor','none','HandleVisibility','off');
        end
    end
end
title(metricName); xlabel('τ'); ylabel('Values');
legend('show','Location','best'); grid on; hold off;
end

function plotdualscale(data, metricName, cfg, colMap)
if ~isfield(data,metricName), return; end
figName = sprintf('%s - Dual Scale',metricName);
figure('Name',figName); clf;

conds = fieldnames(data.(metricName));
if numel(conds)<2, return; end
condLeft  = conds{1};
condRight = conds{2};

yyaxis left;  hold on; hL=[];
if isfield(data.(metricName),condLeft) && isfield(data.(metricName).(condLeft),'valores')
    divided = data.(metricName).(condLeft).valores;
    cellNames = fieldnames(divided); nCells = numel(cellNames);
    if nCells>0
        legendLeftName = sprintf('%s (n=%d)',condLeft,nCells);
        for j=1:nCells
            ct = divided.(cellNames{j});
            if ~istable(ct) || width(ct)<2, continue; end
            if isfield(colMap,metricName) && isfield(colMap.(metricName),condLeft)
                sel = colMap.(metricName).(condLeft);
                if sel.xcol<1 || sel.xcol>width(ct) || sel.ycol<1 || sel.ycol>width(ct), continue; end
                x = toDouble(ct{:,sel.xcol});
                y = toDouble(ct{:,sel.ycol});
            else
                x = toDouble(ct{:,1}); y = toDouble(ct{:,2});
            end
            valid = ~isnan(x) & ~isnan(y); x=x(valid); y=y(valid);
            if isempty(x)||isempty(y)||numel(x)~=numel(y), continue; end
            if nCells==1, intensity = cfg.maxI;
            else, intensity = cfg.minI + (cfg.maxI-cfg.minI)*(j-1)/(nCells-1); end
            color = intensity*cfg.conditionColors(1,:) + (1-intensity)*[1 1 1];
            if isempty(hL)
                hL = plot(x,y,'-o','Color',color,'LineWidth',cfg.lineWidth,'MarkerSize',cfg.markerSizeLine, ...
                          'MarkerFaceColor',color,'MarkerEdgeColor','none','DisplayName',legendLeftName);
            else
                plot(x,y,'-o','Color',color,'LineWidth',cfg.lineWidth,'MarkerSize',cfg.markerSizeLine, ...
                     'MarkerFaceColor',color,'MarkerEdgeColor','none','HandleVisibility','off');
            end
        end
    end
end
ylabel(condLeft);

yyaxis right; hold on; hR=[];
if isfield(data.(metricName),condRight) && isfield(data.(metricName).(condRight),'valores')
    divided = data.(metricName).(condRight).valores;
    cellNames = fieldnames(divided); nCells = numel(cellNames);
    if nCells>0
        legendRightName = sprintf('%s (n=%d)',condRight,nCells);
        for j=1:nCells
            ct = divided.(cellNames{j});
            if ~istable(ct) || width(ct)<2, continue; end
            if isfield(colMap,metricName) && isfield(colMap.(metricName),condRight)
                sel = colMap.(metricName).(condRight);
                if sel.xcol<1 || sel.xcol>width(ct) || sel.ycol<1 || sel.ycol>width(ct), continue; end
                x = toDouble(ct{:,sel.xcol});
                y = toDouble(ct{:,sel.ycol});
            else
                x = toDouble(ct{:,1}); y = toDouble(ct{:,2});
            end
            valid = ~isnan(x) & ~isnan(y); x=x(valid); y=y(valid);
            if isempty(x)||isempty(y)||numel(x)~=numel(y), continue; end
            if nCells==1, intensity = cfg.maxI;
            else, intensity = cfg.minI + (cfg.maxI-cfg.minI)*(j-1)/(nCells-1); end
            % usa segunda fila de conditionColors si existe
            idxR = min(2,size(cfg.conditionColors,1));
            color = intensity*cfg.conditionColors(idxR,:) + (1-intensity)*[1 1 1];
            if isempty(hR)
                hR = plot(x,y,'-o','Color',color,'LineWidth',cfg.lineWidth,'MarkerSize',cfg.markerSizeLine, ...
                          'MarkerFaceColor',color,'MarkerEdgeColor','none','DisplayName',legendRightName);
            else
                plot(x,y,'-o','Color',color,'LineWidth',cfg.lineWidth,'MarkerSize',cfg.markerSizeLine, ...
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
    ax = gca; pos = ax.Position; ax.Position=[pos(1) pos(2) pos(3)*0.72 pos(4)];
    hLeg = legend(legHandles,legNames,'Location','eastoutside');
    hLeg.FontSize = cfg.legendFontSize; hLeg.Box='off';
end
hold off;
end
