%% run_fiji_msd_rootfolder.m
% Ejecuta Fiji en paralelo por:
%   (carpeta de célula) x (bloque de j)
%
% Requiere la macro:
%   msd_range_singlefolder.ijm
%
% Estructura esperada:
%   Root/
%     Cell1/
%       *.tif
%     Cell2/
%       *.tif
%     Cell3/
%       *.tif
%
% Cada tarea lanza:
%   Fiji --headless --run macro "cellDir,jMin,jMax"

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
manualCellNames = {'Cell 1'};
jStart = 1;
jEnd   = 10;
jValues = (jStart:jEnd)';
jRanges = [jValues jValues];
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

nCells  = numel(cellFolders);
nRanges = size(jRanges, 1);
nTasks  = nCells * nRanges;

fprintf('Se procesarán %d células y %d bloques de j (%d tareas en total).\n', ...
    nCells, nRanges, nTasks);

%% 7) Construir lista de tareas
taskCellFolder = strings(nTasks,1);
taskCellDir    = strings(nTasks,1);
taskJMin       = zeros(nTasks,1);
taskJMax       = zeros(nTasks,1);

idx = 1;
for c = 1:nCells
    cellFolder = cellFolders{c};
    cellDir = [rootDir cellFolder '/'];

    for r = 1:nRanges
        taskCellFolder(idx) = string(cellFolder);
        taskCellDir(idx)    = string(cellDir);
        taskJMin(idx)       = jRanges(r,1);
        taskJMax(idx)       = jRanges(r,2);
        idx = idx + 1;
    end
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

%% 9) Ejecutar Fiji
status_all = zeros(nTasks,1);
output_all = strings(nTasks,1);

parfor t = 1:nTasks
    cellDir = char(taskCellDir(t));
    jMin = taskJMin(t);
    jMax = taskJMax(t);

    arg = sprintf('%s,%d,%d', cellDir, jMin, jMax);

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
            taskCellFolder(t), taskJMin(t), taskJMax(t));
    else
        fprintf('%s | j=%d:%d --> ERROR\n', ...
            taskCellFolder(t), taskJMin(t), taskJMax(t));
        fprintf('%s\n', output_all(t));
    end
end

%% 11) Resumen
disp(' ');
disp('================ RESUMEN DE SALIDA ================')
for c = 1:nCells
    cellFolder = cellFolders{c};
    avgDir = [rootDir cellFolder '/Averages'];

    if isfolder(avgDir)
        avgFiles = dir([avgDir '/*.tif']);
        fprintf('%s --> %d promedios en Averages\n', cellFolder, numel(avgFiles));
    else
        fprintf('%s --> sin carpeta Averages\n', cellFolder);
    end
end