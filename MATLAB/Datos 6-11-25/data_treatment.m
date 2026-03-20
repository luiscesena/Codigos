
clc
% Convert the anisotropy and msd data to tables
anisotropy_table = array2table(anisotropy, 'VariableNames', strcat('Anisotropy_', string(1:size(anisotropy, 2))));
msd_table = array2table(intensity, 'VariableNames', strcat('MSD_', string(1:size(intensity, 2))));
% *** NUEVO: 3 condiciones - AJUSTA ESTOS ÍNDICES A TUS DATOS ***
anisotropyfixed = array2table(anisotropy_table{1:11, 2:7});           % FIXED
anisotropylive = array2table(anisotropy_table{14:end, 2:end});         % LIVE  ← CAMBIA XX,YY,ZZ
%anisotropyfccp  = array2table(anisotropy_table{70:end, 2:25});         % FCCP ← CAMBIA AA,BB,CC,DD
msdfixed  = array2table(msd_table{1:11, 2:end});                        % FIXED
msdlive   = array2table(msd_table{14:end, 2:end});                      % LIVE  ← CAMBIA EE,FF,GG              % LIVE  ← CAMBIA EE,FF,GG
%msdfccp   = array2table(msd_table{34:end, 2:10});                      % FCCP ← CAMBIA HH,II,JJ,KK
variables_anisotropy = {"Frame","Area","Mean","StdDev","Min","Max","Median","Kurt"};
variables_msd = {"\tau / \delta t","MSD","SD"};
categories = anisotropy_table.Anisotropy_1;
categories = categories(~cellfun('isempty', categories));
% *** NUEVO: Calcula num_cells para las 3 condiciones ***
num_cells_anisotropy_fixed = ceil(length(anisotropyfixed.Properties.VariableNames) / length(variables_anisotropy));
num_cells_anisotropy_live  = ceil(length(anisotropylive.Properties.VariableNames)  / length(variables_anisotropy));
%num_cells_anisotropy_fccp  = ceil(length(anisotropyfccp.Properties.VariableNames)  / length(variables_anisotropy));
num_cells_msdfixed  = ceil(length(msdfixed.Properties.VariableNames)  / length(variables_msd));
num_cells_msdlive   = ceil(length(msdlive.Properties.VariableNames)   / length(variables_msd));
%num_cells_msdfccp   = ceil(length(msdfccp.Properties.VariableNames)   / length(variables_msd));
% *** NUEVO: Estructura data con las 3 condiciones ***
data = struct('Anisotropy', struct('FIXED', struct('valores', anisotropyfixed, 'num_cell', num_cells_anisotropy_fixed), ...
                               'LIVE',  struct('valores', anisotropylive,  'num_cell', num_cells_anisotropy_live)), ... %'FCCP',  struct('valores', anisotropyfccp,  'num_cell', num_cells_anisotropy_fccp)), ...
              'MSD', struct('FIXED', struct('valores', msdfixed,  'num_cell', num_cells_msdfixed), ...
                            'LIVE',  struct('valores', msdlive,   'num_cell', num_cells_msdlive)));%, ...
                           % 'FCCP',  struct('valores', msdfccp,   'num_cell', num_cells_msdfccp)));
% Divide each table in 'valores' into blocks based on 'num_cell' along columns
for type = fieldnames(data)'
    for condition = fieldnames(data.(type{1}))'
        num_cells = data.(type{1}).(condition{1}).num_cell;
        original_table = data.(type{1}).(condition{1}).valores;
        block_size = ceil(width(original_table) / num_cells);
        
        % Create a new structure to hold the divided tables
        divided_tables = struct();
        
        for i = 1:num_cells
            start_idx = (i-1) * block_size + 1;
            end_idx = min(i * block_size, width(original_table));
            divided_tables.(sprintf('celula_%d', i)) = original_table(:, start_idx:end_idx);
        end
        
        % Update the 'valores' field with the divided tables
        data.(type{1}).(condition{1}).valores = divided_tables;
    end
end
% Iterate over each type (Anisotropy, MSD) and condition (FIXED, LIVE, FCCP)
for type = fieldnames(data)'
    for condition = fieldnames(data.(type{1}))'
        % Access the divided tables
        divided_tables = data.(type{1}).(condition{1}).valores;
        
        % Iterate over each cell in the divided tables
        for i = 1:data.(type{1}).(condition{1}).num_cell
            % Get the current table
            current_table = divided_tables.(sprintf('celula_%d', i));
            
            % Set the variable names from the first row
            current_table.Properties.VariableNames = current_table{1, :};
            
            % Remove the first row
            current_table(1, :) = [];
            
            % Update the divided table with the modified current table
            divided_tables.(sprintf('celula_%d', i)) = current_table;
        end
        
        % Update the 'valores' field with the modified divided tables
        data.(type{1}).(condition{1}).valores = divided_tables;
    end
end