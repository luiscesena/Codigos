%% Comprobar carpetas j<x> entre xMin y xMax
clear; clc;

xMin   = 1;
xMax   = 600;
prefijo = 'j';      % cambia a 'Cell ' para carpetas "Cell 1", "Cell 2", ...

folder = uigetdir('', 'Selecciona la carpeta a comprobar');
if isequal(folder, 0), error('No seleccionaste ninguna carpeta.'); end

existe = false(1, xMax - xMin + 1);
for x = xMin:xMax
    existe(x - xMin + 1) = isfolder(fullfile(folder, sprintf('%s%d', prefijo, x)));
end

faltan = (xMin:xMax);
faltan = faltan(~existe);

fprintf('Encontradas: %d/%d\n', sum(existe), numel(existe));
if isempty(faltan)
    fprintf('Todas las carpetas de %s%d a %s%d existen.\n', prefijo, xMin, prefijo, xMax);
else
    fprintf('Faltan %d carpetas: %s\n', numel(faltan), mat2str(faltan));
end