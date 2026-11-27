%% msdParalelo_porJ_v2.m
clear; clc;

%% 1) Rutas
fiji_exe = 'C:\Users\Luis\Desktop\Fiji\fiji-windows-x64.exe';
fiji_bat = fullfile(fileparts(fiji_exe), 'fiji.bat');

if ~isfile(fiji_bat)
    error('No existe el script: %s', fiji_bat);
end
macro    = 'C:\Users\Luis\Documents\Codigos\MACROS\Parallel_msd.ijm';


%% 2) Seleccionar carpeta raíz
rootDir = uigetdir('', 'Selecciona la carpeta raíz con Cell 1, Cell 2, ...');
if isequal(rootDir, 0)
    error('No seleccionaste ninguna carpeta.');
end
rootDir = char(rootDir);
rootDir = strrep(rootDir, '\', '/');
if rootDir(end) ~= '/'
    rootDir = [rootDir '/'];
end

%% 3) Configuración
processAllCells = false;
manualCellNames = {'Cell 1'};
jMin = 336;      % primer j a procesar
jMax = 360;
numBatches = 24;
numWorkers = 4;
keepDiffs = 0;

%% 4) Verificaciones
if ~isfile(fiji_exe)
    error('No se encontró Fiji en: %s', fiji_exe);
end
if ~isfile(macro)
    error('No se encontró la macro en: %s', macro);
end
if jMin < 1
    error('jMin debe ser >= 1');
end
if jMax < jMin
    error('jMax debe ser >= jMin');
end
if jMax < 1
    error('jMax debe ser >= 1');
end
if numBatches < 1
    error('numBatches debe ser >= 1');
end

%% 5) Detectar subcarpetas Cell*
d = dir(rootDir);
d = d([d.isdir]);
d = d(~ismember({d.name}, {'.','..'}));
allNames = {d.name};
isCell = startsWith(allNames, 'Cell', 'IgnoreCase', true);
allCellNames = allNames(isCell);

if isempty(allCellNames)
    error('No se encontraron subcarpetas tipo Cell* dentro de: %s', rootDir);
end

cellNums = nan(size(allCellNames));
for k = 1:numel(allCellNames)
    tok = regexp(allCellNames{k}, '\d+$', 'match');
    if ~isempty(tok)
        cellNums(k) = str2double(tok{1});
    end
end
[~, orderIdx] = sort(cellNums);
allCellNames = allCellNames(orderIdx);

%% 6) Elegir células
if processAllCells
    cellFolders = allCellNames;
else
    existsMask = ismember(manualCellNames, allCellNames);
    if ~all(existsMask)
        missing = manualCellNames(~existsMask);
        error('Estas carpetas no existen en la raíz: %s', strjoin(missing, ', '));
    end
    cellFolders = manualCellNames;
end

%% 7) Dividir j en batches consecutivos (Opción 2)
nJ        = jMax - jMin + 1;
chunkSize = floor(nJ / numBatches);
remainder = mod(nJ, numBatches);

jStarts = zeros(1, numBatches);
jEnds   = zeros(1, numBatches);

curr = jMin;                      % antes era 1
for b = 1:numBatches
    sizeB = chunkSize;
    if b <= remainder
        sizeB = sizeB + 1;
    end
    jStarts(b) = curr;
    jEnds(b)   = curr + sizeB - 1;
    curr = curr + sizeB;
end

validMask = jStarts <= jEnds;
jStarts = jStarts(validMask);
jEnds   = jEnds(validMask);

fprintf('Batches de j:\n');
for b = 1:numel(jStarts)
    fprintf('  Batch %d: j=%d:%d\n', b, jStarts(b), jEnds(b));
end

%% 8) Construir tareas célula x batch
taskCellFolder = {};
taskCellDir    = {};
taskJStart     = [];
taskJEnd       = [];

for c = 1:numel(cellFolders)
    cellFolder = cellFolders{c};
    cellDir = [rootDir cellFolder '/'];

    for b = 1:numel(jStarts)
        taskCellFolder{end+1,1} = cellFolder;
        taskCellDir{end+1,1}    = cellDir;
        taskJStart(end+1,1)     = jStarts(b);
        taskJEnd(end+1,1)       = jEnds(b);
    end
end

nTasks = numel(taskJStart);
fprintf('\nSe procesarán %d tareas.\n', nTasks);
for t = 1:nTasks
    fprintf('Task %d: %s | j=%d:%d\n', ...
        t, taskCellFolder{t}, taskJStart(t), taskJEnd(t));
end

if nTasks == 0
    error('No hay tareas para ejecutar.');
end

%% 9) Pool paralelo
numWorkers = min(numWorkers, nTasks);
pool = gcp('nocreate');
if isempty(pool)
    parpool('local', numWorkers);
elseif pool.NumWorkers ~= numWorkers
    delete(pool);
    parpool('local', numWorkers);
end

%% 10) Ejecutar Fiji en paralelo
%% 10) Ejecutar Fiji en paralelo y comprobar resultados
status_all = zeros(nTasks, 1);
output_all = strings(nTasks, 1);

% Carpeta independiente para los logs de esta ejecución
logDir = tempname(rootDir);
mkdir(logDir);
fprintf('\nLogs de esta ejecución: %s\n', logDir);

parfor t = 1:nTasks
    cellDir = char(taskCellDir{t});
    jStart  = taskJStart(t);
    jEnd    = taskJEnd(t);

    logFile = fullfile(logDir, sprintf('task_%03d.log', t));

    arg = sprintf('%s|%d|%d|%d', ...
        cellDir, jStart, jEnd, keepDiffs);

   cmd = sprintf( ...
    ['call "%s" --allow-multiple --headless ' ...
     '-macro "%s" "%s" > "%s" 2>&1'], ...
    fiji_bat, macro, arg, logFile);

    [status, shellOutput] = system(cmd);

    % Leer el log específico de esta tarea
    logText = "";
    if isfile(logFile)
        logText = string(fileread(logFile));
    end

    % Buscar los promedios esperados en sus carpetas originales
    missing = [];
    for j = jStart:jEnd
        pattern = fullfile(cellDir, sprintf('j%d', j), ...
            sprintf('*_DiffSquared_Average_j%04d.tif', j));

        files = dir(pattern);
        files = files(~[files.isdir]);

        if isempty(files) || ~any([files.bytes] > 0)
            missing(end+1) = j;
        end
    end

    % Comprobar los resultados independientemente del log
    if ~isempty(missing)
        status = -1;
    elseif status ~= 0
        % Hay archivos, pero el proceso devolvió un error:
        % conservar el código para no ocultarlo.
        logText = logText + newline + ...
            "AVISO: los promedios existen, pero Fiji devolvio un codigo no cero.";
    end

    status_all(t) = status;
    output_all(t) = string(shellOutput) + newline + logText + ...
        newline + "j sin promedio: " + string(mat2str(missing));
end

%% 11) Reporte
disp(' ');
disp('================ RESULTADOS ================')
for t = 1:nTasks
    if status_all(t) == 0
        fprintf('%s | j=%d:%d --> OK\n', ...
            taskCellFolder{t}, taskJStart(t), taskJEnd(t));
    else
        fprintf('%s | j=%d:%d --> ERROR\n', ...
            taskCellFolder{t}, taskJStart(t), taskJEnd(t));
    end

    fprintf('--- LOG DE FIJI ---\n%s\n', output_all(t));
end

%% 12) Recopilar averages desde cada jX hacia Averages
disp(' ');
disp('================ RECOPILANDO AVERAGES ================')

for c = 1:numel(cellFolders)
    cellFolder = cellFolders{c};
    cellDir = [rootDir cellFolder '/'];
    avgDir = [cellDir 'Averages/'];

    if ~isfolder(avgDir)
        mkdir(avgDir);
    end

    copiedCount = 0;

    for j = jMin:jMax
        jDir = fullfile(cellDir, sprintf('j%d', j));
        if ~isfolder(jDir)
            continue;
        end

        avgPattern = fullfile(jDir, sprintf('*_DiffSquared_Average_j%04d.tif', j));
        avgFiles = dir(avgPattern);

        for k = 1:numel(avgFiles)
            src = fullfile(avgFiles(k).folder, avgFiles(k).name);
            dst = fullfile(avgDir, avgFiles(k).name);
            copyfile(src, dst);
            copiedCount = copiedCount + 1;
        end
    end

    fprintf('%s --> %d averages copiados a Averages\n', cellFolder, copiedCount);
end

%% 13) Verificación final
disp(' ');
disp('================ VERIFICACIÓN FINAL ================')

for c = 1:numel(cellFolders)
    cellFolder = cellFolders{c};
    avgDir = [rootDir cellFolder '/Averages'];

    if ~isfolder(avgDir)
        fprintf('%s --> carpeta Averages no existe\n', cellFolder);
        continue;
    end

    files = dir(fullfile(avgDir, '*.tif'));
    names = {files.name};

    foundJ = [];
    for k = 1:numel(names)
        tok = regexp(names{k}, '_j(\d+)\.tif$', 'tokens');
        if ~isempty(tok)
            foundJ(end+1) = str2double(tok{1}{1});
        end
    end

    foundJ = unique(foundJ);
    foundJ = foundJ(foundJ >= jMin & foundJ <= jMax);   % ignora j de ejecuciones previas
    expectedJ = jMin:jMax;
    missingJ = setdiff(expectedJ, foundJ);
    
    fprintf('%s --> %d/%d j encontrados (j=%d:%d)\n', ...
        cellFolder, numel(foundJ), numel(expectedJ), jMin, jMax);
    if isempty(missingJ)
        fprintf('  --> Todos los j de %d a %d presentes.\n', jMin, jMax);
    else
        fprintf('  --> Faltan %d j. Primeros 10 faltantes: ', numel(missingJ));
        disp(missingJ(1:min(10, end)));
    end
end