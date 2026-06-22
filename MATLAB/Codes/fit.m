function T = fit(data, varargin)
% FIT Ajusta modelos lineales a datos por métrica/condición/célula (Anisotropy, MSD).
% Devuelve tabla T con parámetros (a, b, R², CI%). Soporta export CSV.
% Uso: T = fit(data); o T = fit(data, 'Interactive', false, 'ExportCSV', true);

% ---------------- Parsear opciones ----------------
p = inputParser;
addParameter(p, 'Interactive',   true,  @islogical);
addParameter(p, 'ExportCSV',     true,  @islogical);
addParameter(p, 'CSVfile',       '',    @ischar);
addParameter(p, 'SaveFitObjects',false, @islogical);
addParameter(p, 'CIpercent',     95,    @(x) isnumeric(x) && isscalar(x) && x>=0 && x<=100);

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
alphaCI         = 1 - CIpercent/100;

% ---------------- Configuración ----------------
cfg.xDensePoints = 200;

% ---------------- Validaciones ----------------
if ~isstruct(data)
    error('La entrada data debe ser una estructura con las métricas esperadas.');
end

% ---------------- Métricas y colMap ----------------
metrics = {'Anisotropy','MSD'};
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

% ---------------- Ajustes lineales ----------------
allFits = struct([]);
entryIdx = 0;

for mi = 1:numel(metrics)
    metricName = metrics{mi};
    if ~isfield(data, metricName), continue; end
    
    allConditions = fieldnames(data.(metricName));
    
    for ci = 1:numel(allConditions)
        condName = allConditions{ci};
        
        if ~isfield(data.(metricName), condName) || ...
           ~isfield(data.(metricName).(condName),'valores')
            fprintf('No hay datos para %s.%s — se salta.\n', metricName, condName);
            continue;
        end
        
        divided = data.(metricName).(condName).valores;
        cellNames = fieldnames(divided);
        nCells = numel(cellNames);
        if nCells == 0, continue; end
        
        for j = 1:nCells
            cellField = cellNames{j};
            ct = divided.(cellField);
            if ~istable(ct) || width(ct) < 2
                warning('Skipping %s %s: not a table or too few columns', condName, cellField);
                continue;
            end
            
            % colMap
            if ~isfield(colMap, metricName) || ~isfield(colMap.(metricName), condName)
                warning('No colMap para %s.%s — skipping %s', metricName, condName, cellField);
                continue;
            end
            sel = colMap.(metricName).(condName);
            if ~isnumeric(sel.xcol) || ~isnumeric(sel.ycol) || ...
               sel.xcol<1 || sel.ycol<1 || sel.xcol>width(ct) || sel.ycol>width(ct)
                warning('Column indices out of range para %s.%s cell %s', metricName, condName, cellField);
                continue;
            end
            
            xraw = ct{:,sel.xcol};
            yraw = ct{:,sel.ycol};
            x = toDouble(xraw);
            y = toDouble(yraw);
            valid = ~isnan(x) & ~isnan(y);
            x = x(valid); y = y(valid);
            if numel(x) < 3
                fprintf('Skipping %s %s: insufficient valid points (%d)\n', condName, cellField, numel(x));
                continue;
            end
            
            % Eliminar segundo punto en LIVE
            x2 = x; y2 = y;
            if strcmp(condName, 'LIVE')
                if numel(x2) >= 4
                    x2(2) = []; y2(2) = [];
                else
                    warning('LIVE not enough points to remove second point para %s (%d). Skipping.', cellField, numel(x));
                    continue;
                end
            end
            
            % Fit lineal
            try
                fitresult = fit(x2, y2, 'poly1');
            catch ME
                warning('Fit failed for %s %s: %s', metricName, cellField, ME.message);
                continue;
            end
            
            if isprop(fitresult, 'p1') && isprop(fitresult, 'p2')
                a = fitresult.p1; b = fitresult.p2;
            else
                p = polyfit(x2, y2, 1); a = p(1); b = p(2);
            end
            
            yfit = feval(fitresult, x2);
            R2 = 1 - sum((y2 - yfit).^2) / sum((y2 - mean(y2)).^2);
            
            % CI
            try
                ci = confint(fitresult, alphaCI);
            catch
                try
                    ci = confint(fitresult);
                catch
                    ci = NaN(2,2);
                end
            end
            cilower = ci(1,:);
            ciupper = ci(2,:);
            
            % Guardar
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
        end
    end
end

% ---------------- Exportar ----------------
if ~isempty(allFits)
    T = struct2table(allFits);
else
    T = table();
    warning('No se obtuvieron ajustes; T vacío.');
end

if doExport && ~isempty(T)
    if ~isempty(csvFile)
        try
            writetable(T, csvFile);
            fprintf('CSV guardado en %s\n', csvFile);
        catch ME
            warning('No se pudo escribir CSV en %s: %s', csvFile, ME.message);
        end
    else
        [fname, fpath] = uiputfile('*.csv', 'Guardar resultados de ajuste como CSV');
        if ~isequal(fname,0) && ~isequal(fpath,0)
            fullFileName = fullfile(fpath, fname);
            try
                writetable(T, fullFileName);
                fprintf('Resultados exportados a %s\n', fullFileName);
            catch ME
                warning('No se pudo escribir CSV: %s', ME.message);
            end
        end
    end
end
end

% === FUNCIONES AUXILIARES ===
function colMap = selectColumnsInteractive(data, metrics)
colMap = struct();
for mi = 1:numel(metrics)
    metricName = metrics{mi};
    if ~isfield(data, metricName), continue; end
    conditions = fieldnames(data.(metricName));
    for ci = 1:numel(conditions)
        condName = conditions{ci};
        valores = data.(metricName).(condName);
        if isfield(valores, 'valores'), valores = valores.valores; end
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
                vars = arrayfun(@(x)sprintf('col%d',x), 1:ncol, 'UniformOutput', false);
            else
                continue;
            end
        end
        
        fprintf('\n%s - %s\n', metricName, condName);
        for v = 1:numel(vars), fprintf(' %2d: %s\n', v, vars{v}); end
        
        [selX, okX] = listdlg('PromptString', sprintf('Columna X para %s - %s', metricName, condName), ...
                              'SelectionMode', 'single', 'ListString', vars, 'ListSize', [300 300]);
        if ~okX, selX = 1; fprintf('X=columna %d por defecto.\n', selX); end
        
        [selY, okY] = listdlg('PromptString', sprintf('Columna Y para %s - %s', metricName, condName), ...
                              'SelectionMode', 'single', 'ListString', vars, 'ListSize', [300 300]);
        if ~okY, selY = min(2, numel(vars)); fprintf('Y=columna %d por defecto.\n', selY); end
        
        if ~isfield(colMap, metricName), colMap.(metricName) = struct(); end
        colMap.(metricName).(condName).xcol = selX;
        colMap.(metricName).(condName).ycol = selY;
        
        fprintf('- %s-%s: X=%d (%s) Y=%d (%s)\n', metricName, condName, selX, vars{selX}, selY, vars{selY});
    end
end
fprintf('\nSelección completada.\n');
end

function out = toDouble(raw)
if isnumeric(raw), out = double(raw(:)); return; end
if iscell(raw)
    if all(cellfun(@(z)isnumeric(z)&&isscalar(z), raw))
        try, out = cell2mat(raw(:)); return; catch, end
    end
    out = str2double(string(raw(:))); return;
end
if isstring(raw) || ischar(raw), out = str2double(string(raw(:))); return; end
try, out = double(raw(:)); catch, out = NaN(numel(raw),1); end
end
