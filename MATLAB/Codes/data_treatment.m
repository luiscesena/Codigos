clc

cleanA = true;   cleanM = false;       % MSD sin Hampel
win = 15; % ventana para calcular la mediana movil
thr = 5; %numero de desviasiones de la mediana
% Variables que exporta Fiji — modificar si cambia el pipeline
variables = ["Frame","Area","Mean","StdDev","Min","Max","Median","Skew","Kurt"];

% Ensamblar tablas de condiciones importadas desde Fiji
Anisotropy = table(Anisotropy_Fixed, Anisotropy_Living);%, Anisotropy_FCCP);
MSD        = table(MSD_Fixed,MSD_Living);%,MSD_FCCP);

% Anisotropy = table(Anisotropy_Fixed, Anisotropy_Living, Anisotropy_FCCP);
% MSD        = table(MSD_Fixed, MSD_Living, MSD_FCCP);

conditions_Anisotropy = Anisotropy.Properties.VariableNames;
conditions_MSD        = MSD.Properties.VariableNames;

data = struct;

%% ===== Anisotropy ===
AnisotropyStruct = struct();
prefix_A = "Anisotropy_";

for i = 1:numel(conditions_Anisotropy)
    name = conditions_Anisotropy{i};
    T    = Anisotropy.(name);

    % Detectar nombre de condición
    if startsWith(name, prefix_A)
        condName = extractAfter(name, strlength(prefix_A));
    else
        condName = "AnisotropyTable";
    end
    condName = regexprep(condName, '[^a-zA-Z0-9_]', '_');

    % Split de tabla por célula — reutiliza splitTableByCells
    [subTables, rep] = splitTableByCells(T, variables, cleanA, win, thr);
    fprintf('%s: %.2f %% outliers (max %.2f %%), %d celulas\n', ...
            condName, mean(rep(:,2)), max(rep(:,2)), size(rep,1));

    numCelulas = cellstr("cell" + string(1:numel(subTables)));
    Tcells     = cell2table(subTables, 'VariableNames', numCelulas);

    % Acumular en struct (evita assignin)
    AnisotropyStruct.(condName) = Tcells;
end

data.Anisotropy = struct2table(AnisotropyStruct);

%% ===== MSD =====
MSDStruct = struct();
prefix_M  = "MSD_";

for i = 1:numel(conditions_MSD)
    name = conditions_MSD{i};
    T    = MSD.(name);

    % Detectar nombre de condición
    if startsWith(name, prefix_M)
        condName = extractAfter(name, strlength(prefix_M));
    else
        condName = "MSDTable";
    end
    condName = regexprep(condName, '[^a-zA-Z0-9_]', '_');

    % Split de tabla por célula — reutiliza splitTableByCells
    [subTables, ~] = splitTableByCells(T, variables, cleanM, win, thr);

    numCelulas = cellstr("cell" + string(1:numel(subTables)));
    Tcells     = cell2table(subTables, 'VariableNames', numCelulas);

    MSDStruct.(condName) = Tcells;
end

data.MSD = struct2table(MSDStruct);
