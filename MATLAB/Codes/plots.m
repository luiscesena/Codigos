function plots(data, varargin)
    topFields = fieldnames(data); % Anisotropy y MSD

    for i = 1:numel(topFields)
        sub = data.(topFields{i});
        subVars = sub.Properties.VariableNames; % Fixed, Living, etc.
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
 %% Plotting
    colors = [0 0 1; 1 0 0;0 1 0];
    for j = 1:numel(topFields)
        figure;
        legendHandles = gobjects(1, numel(subVars));
        legendNames   = subVars; 

        for k = 1:numel(subVars)
            for i = 1:numel(cellFields{k})
                xaxis=celulas{j, k}.(cellFields{k}{i}){:}.Frame;
                yaxis=celulas{j, k}.(cellFields{k}{i}){:}.Mean;
                if k== 1
                    h=plot(xaxis,yaxis,'Color',colors(k,:),'LineWidth',1,'LineStyle','-','DisplayName',subVars{k});%'Marker','square',
                elseif k==2
                    h=plot(xaxis,yaxis,'Color',colors(k,:),'LineWidth',1,'LineStyle','-','DisplayName',subVars{k});%'Marker','*',
                else
                    h=plot(xaxis,yaxis,'Color',colors(k,:),'LineWidth',1,'LineStyle','-','DisplayName',subVars{k});%'Marker','*',
                end 
                hold on;
                if i == 1
                    legendHandles(k) = h;
                else
                    set(h, 'HandleVisibility', 'off');  % que no añada entradas nuevas
                end
            end
        end
        grid on; 
        hold off;
        title([topFields{j}]);
        if j==1
            xlabel([celulas{j,k}.(cellFields{k}{1}){:}.Properties.VariableNames{1}],"FontSize",14);
        else
            xlabel('n','FontSize',14);
        end
        ylabel([topFields{j}, ' value (A.U.)'],"FontSize",14);
        legend(legendHandles, 'Location', 'best');
    end

        
    end
