%% Functions


function [celulas, cellFields,subVars] = buildCellsAndFields(data, topFields,celulas,subVars,cellFields)
    for j= 1:numel(topFields)
        for k = 1:numel(subVars)
            celulas{j,k} = data.(topFields{j}).(subVars{k});
            flds             = fieldnames(celulas{j,k});
            isCellField      = startsWith(flds, 'cell'); % "cell1","cell2",...
            cellFields{k}    = flds(isCellField);
        end
    end
end

function [all_means, edges, xmax, xmin, xmid] = computeCommonEdges(celulas, cellFields, nBins,topFields,subVars)
    
    all_means = cell(numel(topFields), numel(subVars));   % all_means{j} = todos los Mean de ese topField
    xmin      = nan(numel(topFields), 1);    % xmin(j) para cada topField
    xmax      = nan(numel(topFields), 1);    % xmax(j)
    edges     = cell(numel(topFields), 1);   % edges{j} = vector de edges para ese topField
    xmid      = cell(numel(topFields), 1);   % xmid{j} = centros de bin para ese topField
    for j = 1:numel(topFields)
        all_means{j} = [];
        for k = 1:numel(subVars)
            for i = 1:numel(cellFields{k}) %Todas las celulas. 
                vals = celulas{j,k}.(cellFields{k}{i}){:}.Mean;
                % "all_means" va a guardar todos los means para de todas
                % las celulas para fixed y living, para encontrar los
                % bordes en comun. Esto con fines de la grafica final. 
                all_means{j,k} = [all_means{j,k}; vals(:)];

            end
            if isempty(all_means{j,k})
               warning('No hay datos de Mean para %s, se salta.', topFields{j});
            end
        end
        all_vals = [all_means{j,:}];  % concatena los k en una sola celda fila
        all_vals = [all_vals(:)];     % convierte a vector numérico
        range_all = range(all_vals);

        %range_all = range(all_means{j,:}); %Range of all the data. Max value - min value
        if range_all <= 0
            range_all = 0.02; % mínimo para evitar degeneracias
        end
        xmin(j) = min(all_vals) - 0.1*range_all;
        xmax(j) = max(all_vals) + 0.1*range_all;
        edges{j} = linspace(xmin(j), xmax(j), nBins+1); %Range for the plot split in nBins
        xmid{j}  = 0.5*(edges{j}(1:end-1) + edges{j}(2:end)); %Half of the bin (Example: if edges =[0.3, 0.5, 0.7], xmid=[0.4, 0.6]
    end
end

function [a_cell, D_cell] = computeDriftDiff(x0, dx, idxBins, dt, nSubVars, cellFields)
    a_cell = cell(nSubVars, size(x0,2));   % a_cell{k,i}(b)
    D_cell = cell(nSubVars, size(x0,2));   % D_cell{k,i}(b)
    nBins  = numel(idxBins);
    
    for k = 1:nSubVars         % recorre condiciones
        for i = 1:numel(cellFields{k})   % recorre células de la condición
            a_cell{k,i} = nan(1, nBins);
            D_cell{k,i} = nan(1, nBins);
            for b = 1:nBins
                idx = idxBins{b}{k,i};   % índices dentro de x0{k,i}
                if isempty(idx) || numel(idx) < 5
                    continue;            % poca estadística → NaN
                end
                dx_bin = dx{k,i}(idx);   % incrementos que salen de ese bin
                a_cell{k,i}(b) = mean(dx_bin) / dt;
                D_cell{k,i}(b) = var(dx_bin, 1) / (2*dt);
            end
            a_cell{k,i} = fillmissing(a_cell{k,i}, 'linear', 'EndValues', 'nearest');
            D_cell{k,i} = fillmissing(D_cell{k,i}, 'linear', 'EndValues', 'nearest');
            D_cell{k,i}(D_cell{k,i} <= 0 | ~isfinite(D_cell{k,i})) = eps;
        end
    end
end

function J_cell = computeFlux(a_cell, D_cell, P, xmid)
    J_cell = cell(size(P));
    for k = 1:size(P,1)
        for i = 1:size(P,2)
            if isempty(P{k,i}) || isempty(a_cell{k,i}) || isempty(D_cell{k,i})
                J_cell{k,i} = [];
                continue;
            end
            DP          = D_cell{k,i} .* P{k,i};
            J_cell{k,i} = a_cell{k,i} .* P{k,i} - gradient(DP, xmid);
        end
    end
end

