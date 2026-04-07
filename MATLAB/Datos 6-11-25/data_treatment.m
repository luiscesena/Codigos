
clc
Anisotropy=table(Anisotropy_Living,Anisotropy_Fixed);
MSD=table(MSD_Living,MSD_Fixed);
%We identify all the conditions (Fixed, Licing, FCCp, etc)
conditions_Anisotropy=Anisotropy.Properties.VariableNames;
conditions_MSD=MSD.Properties.VariableNames;
%All the variables Fiji gives us. IMPORTANT TO MODIFY IF NEEDED.
variables= ["Frame","Area","Mean","StdDev","Min","Max","Median","Skew","Kurt"];

%We initialize the structure data to store al the data
data=struct;

%This loop ensures we go trough all the conditions no matter how many
for i= 1:numel(conditions_Anisotropy)
    
    % "name" would be the condition (Anisotropy_Living, Anisotropy,Fixed)
    name=conditions_Anisotropy{i};
    T=Anisotropy.(name);%Anisotropy.Anisotropy_Living/Anisotropy_Fixed
%% We obtain the condition

    % In this loop we obtain the condition in a name to name a future table
    % like that
    prefix = "Anisotropy_";%All the initial imported tables have this structure
    if startsWith(name, prefix)
        suffixText = extractAfter(name, strlength(prefix)); %We extract the condition
    else
        suffixText = ""; % empty if prefix not present
    end
    detectedCondition= suffixText; %Final variable with the condition. 
 %% We split the table into smaller tables in here. 

    %Total number of cells
    cells=numel(T.Properties.VariableNames)/numel(variables);

    %Presaved space for the individual tables per cell
    celulas=cell(1:cells);

    %Loop to split tables per cell and store them. 
    for k=1:cells
        celulas{k} = T(:, 1:numel(variables));
        celulas{k}.Properties.VariableNames=variables; 
        T(:, 1:numel(variables))=[];
    end
    %Cells with the names of the future tables. It goes like
    %"cell1,"cell2",...,"celln". Automatically detected by "cells" computed
    %previously. 
    numCelulas = cellstr("cell" + string(1:cells));

    % Construir una cell array con las subtablas
    subTables = cell(1,cells);
    for k = 1:cells
        subTables{k} = celulas{k};

    %% Quitamos los outlayers de los datos. 
        % Crear la subtabla de la célula k
        subTables{k}.Properties.VariableNames = variables;
        
        % Señal de interés
        y = subTables{k}.Mean;  
    
        % --- Detección local de outliers (Hampel / movmedian) + relleno ---
        win = 9;                        % ventana impar; ajusta según tu serie
        thr = 3;                        % factor de umbral (≈3 MAD locales)
    
        % Rellenar outliers y obtener máscara lógica
        [yClean, isOutlier] = filloutliers(y, "linear", ...
                                          "movmedian", win, ...
                                          "ThresholdFactor", thr);
    
        % Guardar resultados en la tabla
        subTables{k}.Mean_isOutlier_local = isOutlier;
        subTables{k}.Mean_clean           = yClean;
    
        % Si SOLO quieres la señal limpia, puedes sobreescribir Mean:
        subTables{k}.Mean = yClean;
       
    end
    % Convertir a tabla con nombres de variables por celda
    Tcells = cell2table(subTables, 'VariableNames', numCelulas);

    

%% We rename the table "Tcells" as the condition detected "Fixed", "Living", etc. 
    
% We just make sure it is a valid name
if isempty(detectedCondition)
    varName = "AnisotropyTable";
else
    varName = regexprep(detectedCondition, '[^a-zA-Z0-9_]', '_');
    if ~isempty(regexp(varName(1), '\d', 'once'))
        varName = "_" + varName;
    end
end

% New table with the same values as Tcells but with the name of
% "detectedSuffix"
assignin('base', char(varName), Tcells);

end
%% We Assign Fixed, Living, FCCP (if so) to a new Anisotropy Table
Anisotropy=table(Fixed, Living);
%%  Same process but for MSD 
   %This loop ensures we go trough all the conditions no matter how many
for i= 1:numel(conditions_MSD)

    
    % "name" would be the condition (Anisotropy_Living, Anisotropy,Fixed)
    name=conditions_MSD{i};
    T=MSD.(name);%Anisotropy.Anisotropy_Living/Anisotropy_Fixed
%% We obtain the condition

    % In this loop we obtain the condition in a name to name a future table
    % like that
    prefix = "MSD_";%All the initial imported tables have this structure
    if startsWith(name, prefix)
        suffixText = extractAfter(name, strlength(prefix)); %We extract the condition
    else
        suffixText = ""; % empty if prefix not present
    end
    detectedCondition= suffixText; %Final variable with the condition. 
 %% We split the table into smaller tables in here. 

    %Total number of cells
    cells=numel(T.Properties.VariableNames)/numel(variables);

    %Presaved space for the individual tables per cell
    celulas=cell(1:cells);

    %Loop to split tables per cell and store them. 
    for k = 1:cells

        subTables{k} = celulas{k};
        % Crear la subtabla de la célula k
        subTables{k} = T(:, 1:numel(variables));
        subTables{k}.Properties.VariableNames = variables;
    
        % Señal de interés
        y = subTables{k}.Mean;          % asumimos columna numérica
    
        % --- Detección local de outliers (Hampel / movmedian) + relleno ---
        win = 9;                        % ventana impar; ajusta según tu serie
        thr = 3;                        % factor de umbral (≈3 MAD locales)
    
        % Rellenar outliers y obtener máscara lógica
        [yClean, isOutlier] = filloutliers(y, "linear", ...
                                          "movmedian", win, ...
                                          "ThresholdFactor", thr);
    
        % Guardar resultados en la tabla
        subTables{k}.Mean_isOutlier_local = isOutlier;
        subTables{k}.Mean_clean           = yClean;
    
        % Si SOLO quieres la señal limpia, puedes sobreescribir Mean:
        subTables{k}.Mean = yClean;
    
        % Seguir descartando las columnas usadas en T (como en tu código original)
        T(:, 1:numel(variables)) = [];
    end
    %Cells with the names of the future tables. It goes like
    %"cell1,"cell2",...,"celln". Automatically detected by "cells" computed
    %previously. 
    numCelulas = cellstr("cell" + string(1:cells));

    % Convertir a tabla con nombres de variables por celda
    Tcells = cell2table(subTables, 'VariableNames', numCelulas);
%% We rename the table "Tcells" as the condition detected "Fixed", "Living", etc. 
    
% We just make sure it is a valid name
if isempty(detectedCondition)
    varName = "MSDTable";
else
    varName = regexprep(detectedCondition, '[^a-zA-Z0-9_]', '_');
    if ~isempty(regexp(varName(1), '\d', 'once'))
        varName = "_" + varName;
    end
end

% New table with the same values as Tcells but with the name of
% "detectedSuffix"
assignin('base', char(varName), Tcells);

end
%% We assing Fixed, Living, FCCP (if so) to a new MSD table
MSD=table(Fixed, Living);

%% Final asignation 
data.Anisotropy=Anisotropy;
data.MSD=MSD;
