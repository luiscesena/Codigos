function histogramas(data)
    %% Defininig varaibles we are going to use to store data. 
    topFields = fieldnames(data); %Anisotropy and MSD
    for i = 1:numel(topFields)
        sub = data.(topFields{i});
        subVars = sub.Properties.VariableNames;%Fixed, Living, FCCP, ...         
    end
    % Recolección de cellFields por cada sub (manteniendo nombres de variables)
    cellFields = cell(1, numel(subVars)); % cada columna corresponde a una subVar
    % inicializar celulas como cell array con tamaño [numel(topFields), numel(subVars)]
    celulas = cell(numel(topFields), numel(subVars));
    %% Storing data
    for j = 1:numel(topFields)
        for k = 1:numel(subVars)
            % Guardar la tabla/estructura en la posición {j,k}
            celulas{j,k} = data.(topFields{j}).(subVars{k});
            flds = fieldnames(celulas{j,k}); % todos los campos en "celulas"
            isCellField = startsWith(flds, 'cell');
            % Guardar los valores de flds(isCellField) en la columna k de cellFields
            cellFields{k} = flds(isCellField);
        end
    end
    %% Plotting the histograms
    % El resto del código existente utiliza cellFields como antes
    % Preallocate a cell array to hold the Mean arrays and track numeric lengths
    for j = 1:numel(topFields)
        figure
        for k = 1:numel (subVars)
            colors = lines(numel(subVars)); % distinct colors for each subVar
            for i = 1:numel(cellFields{k})
                dataToPlot = celulas{j, k}.(cellFields{k}{i}){:}.Mean;
                h = histogram(dataToPlot,10, 'FaceColor', colors(k,:), 'EdgeColor', 'none', 'Normalization','pdf');
                hold on
                %Create legend entry for this subVar (one entry per k)
                if i == 1
                    % only add one legend entry per subVar per histogram call
                    legendEntries{k} = subVars{k};
                end
            end
            title(['Histogram of ', topFields{j}, ' normalized (PDF)']);
            xlabel(topFields{j});
            ylabel('Frequency');
            grid on
            % Apply legend with one entry for each subVar, matching colors
            % Create dummy invisible patches to ensure legend colors match
            for kk = 1:numel(subVars)
                lh(kk) = patch(NaN,NaN,colors(kk,:),'Visible','off');
            end
            legend(lh, subVars, 'Interpreter','none');
        end
        hold off
    
    end

    %% Plotting the Skew
    % El resto del código existente utiliza cellFields como antes
    % Preallocate a cell array to hold the Mean arrays and track numeric lengths
    for j = 1:1%numel(topFields); quitar el 1 y descomentar si se quiere calcular tambien para MSD
        figure
        for k = 1:numel (subVars)
            colors = lines(numel(subVars)); % distinct colors for each subVar
            for i = 1:numel(cellFields{k})
                dataToPlot = celulas{j, k}.(cellFields{k}{i}){:}.Skew;
                h = histogram(dataToPlot,10, 'FaceColor', colors(k,:), 'EdgeColor', 'none');
                hold on
                %Create legend entry for this subVar (one entry per k)
                if i == 1
                    % only add one legend entry per subVar per histogram call
                    legendEntries{k} = subVars{k};
                end
            end
            title('Histogram of Skew');
            xlabel('Skew');
            ylabel('Frequency');
            grid on
            % Apply legend with one entry for each subVar, matching colors
            % Create dummy invisible patches to ensure legend colors match
            for kk = 1:numel(subVars)
                lh(kk) = patch(NaN,NaN,colors(kk,:),'Visible','off');
            end
            legend(lh, subVars, 'Interpreter','none');
        end
        hold off
    
    end
    %% Plotting the Kurt
    % El resto del código existente utiliza cellFields como antes
    % Preallocate a cell array to hold the Mean arrays and track numeric lengths
    for j = 1:1 %numel(topFields); Quitar el 1 y descomentar si se quiere calcular tambien para MSD
        figure
        for k = 1:numel (subVars)
            colors = lines(numel(subVars)); % distinct colors for each subVar
            for i = 1:numel(cellFields{k})
                dataToPlot = celulas{j, k}.(cellFields{k}{i}){:}.Kurt;
                h = histogram(dataToPlot,10, 'FaceColor', colors(k,:), 'EdgeColor', 'none');
                hold on
                %Create legend entry for this subVar (one entry per k)
                if i == 1
                    % only add one legend entry per subVar per histogram call
                    legendEntries{k} = subVars{k};
                end
            end
            title('Histogram of Kurt');
            xlabel('Kurt');
            ylabel('Frequency');
            grid on
            % Apply legend with one entry for each subVar, matching colors
            % Create dummy invisible patches to ensure legend colors match
            for kk = 1:numel(subVars)
                lh(kk) = patch(NaN,NaN,colors(kk,:),'Visible','off');
            end
            legend(lh, subVars, 'Interpreter','none');
        end
        hold off
    
    end


end
