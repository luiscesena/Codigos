%% msdParalelo_jBatches.m
clear; clc;

%% 1) Rutas
fiji_exe = 'C:\Users\Luis\Desktop\Fiji\fiji-windows-x64.exe';
macro    = 'C:\Users\Luis\Documents\Codigos\MACROS\Parallel_msd.ijm';

%% 2) Seleccionar carpeta raíz
rootDir = uigetdir('', 'Selecciona la carpeta raíz con Cell1, Cell2, ...');
rootDir = char(rootDir);

if isequal(rootDir, 0)
    error('No seleccionaste ninguna carpeta.');
end

rootDir = strrep(rootDir, '\', '/');
if rootDir(end) ~= '/'
    rootDir = [rootDir '/'];
end

%% 3) Configuración
processAllCells = true;
manualCellNames = {'Cell1'};

jBatchSize = 25;   % tamaño del bloque de j, elegido manualmente
numWorkers = 4;

%% 4) Verificaciones
if ~isfile(fiji_exe)
    error('No se encontró Fiji en: %s', fiji_exe);
end

if ~isfile(macro)
    error('No se encontró la macro en: %s', macro);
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

%% 7) Construir tareas por bloques de j
taskCellFolder = {};
taskCellDir    = {};
taskJStart     = [];
taskJEnd       = [];

for c = 1:numel(cellFolders)
    cellFolder = cellFolders{c};
    cellDir = [rootDir cellFolder '/'];

    tifFiles1 = dir([cellDir '*.tif']);
    tifFiles2 = dir([cellDir '*.tiff']);
    nFrames = numel(tifFiles1) + numel(tifFiles2);

    if nFrames == 0
        warning('No hay TIFFs en %s. Se omite.', cellFolder);
        continue;
    end

    maxJ = 300;%floor(nFrames / 2);

    jStarts = 1:jBatchSize:maxJ;
    jEnds   = min(jStarts + jBatchSize - 1, maxJ);

    for b = 1:numel(jStarts)
        taskCellFolder{end+1,1} = cellFolder;
        taskCellDir{end+1,1}    = cellDir;
        taskJStart(end+1,1)     = jStarts(b);
        taskJEnd(end+1,1)       = jEnds(b);
    end
end

nTasks = numel(taskJStart);

fprintf('Se procesarán %d tareas.\n', nTasks);

for t = 1:nTasks
    fprintf('Task %d: %s | j=%d:%d\n', ...
        t, taskCellFolder{t}, taskJStart(t), taskJEnd(t));
end

if nTasks == 0
    error('No hay tareas para ejecutar.');
end

%% 8) Pool paralelo
numWorkers = min(numWorkers, nTasks);
pool = gcp('nocreate');
if isempty(pool)
    parpool('local', numWorkers);
elseif pool.NumWorkers ~= numWorkers
    delete(pool);
    parpool('local', numWorkers);
end

%% 9) Ejecutar Fiji en paralelo
status_all = zeros(nTasks,1);
output_all = strings(nTasks,1);

parfor t = 1:nTasks
    cellDir = char(taskCellDir{t});
    jStart = taskJStart(t);
    jEnd   = taskJEnd(t);

    arg = sprintf('%s,%d,%d', cellDir, jStart, jEnd);

    cmd = sprintf('"%s" --headless -macro "%s" "%s"', ...
        fiji_exe, macro, arg);

    [status, cmdout] = system(cmd);

    status_all(t) = status;
    output_all(t) = string(cmdout);
end

%% 10) Reporte
disp(' ');
disp('================ RESULTADOS ================')
for t = 1:nTasks
    if status_all(t) == 0
        fprintf('%s | j=%d:%d --> OK\n', ...
            taskCellFolder{t}, taskJStart(t), taskJEnd(t));
    else
        fprintf('%s | j=%d:%d --> ERROR\n', ...
            taskCellFolder{t}, taskJStart(t), taskJEnd(t));
        fprintf('%s\n', output_all(t));
    end
end

%% 11) Resumen
disp(' ');
disp('================ RESUMEN DE SALIDA ================')
for c = 1:numel(cellFolders)
    cellFolder = cellFolders{c};
    avgDir = [rootDir cellFolder '/Averages'];

    if isfolder(avgDir)
        avgFiles = dir([avgDir '/*.tif']);
        fprintf('%s --> %d promedios en Averages\n', cellFolder, numel(avgFiles));
    else
        fprintf('%s --> sin carpeta Averages\n', cellFolder);
    end
end