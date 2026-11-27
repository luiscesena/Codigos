function AnalisisTermodinamico(data)
    K_b=1.380649e-23; %Constante de boltzman 
    dt=0.07; %segs
    topFields = fieldnames(data);   %{'Anisotropy','MSD'}

    for f=1:1 %dummy for
    for j = 1:numel(topFields)

        %% Reading conditions and setting variables. 
        sub = data.(topFields{j});
        subVars = sub.Properties.VariableNames;     % Fixed, Living, FCCP

        % celulas{j,k} = estructura con cell1, cell2, ...
        celulas    = cell(numel(topFields), numel(subVars));
        cellFields = cell(1, numel(subVars));       % Cell1, cell2,...

        for k = 1:numel(subVars)
            celulas{j,k} = data.(topFields{j}).(subVars{k});
            flds = fieldnames(celulas{j,k});
            isCellField = startsWith(flds, 'cell'); % solo campos tipo "cell1","cell2",...
            cellFields{k} = flds(isCellField);
        end

        %% --- 2) Construir TODOS los Mean para fijar los edges comunes ---
        all_means = [];
        for k = 1:numel(subVars)
            for i = 1:numel(cellFields{k}) %Todas las celulas. 
                vals = celulas{j,k}.(cellFields{k}{i}){:}.Mean;
                % "all_means" va a guardar todos los means para de todas
                % las celulas para fixed y living, para encontrar los
                % bordes en comun. Esto con fines de la grafica final. 
                all_means = [all_means; vals(:)];

            end
        end

        if isempty(all_means)
            warning('No hay datos de Mean para %s, se salta.', topFields{j});
            continue;
        end

        nBins = 12;
        range_all = range(all_means); %Range of all the data. Max value - min value
        if range_all <= 0
            range_all = 0.02; % mínimo para evitar degeneracias
        end
        xmin = min(all_means) - 0.1*range_all;
        xmax = max(all_means) + 0.1*range_all;
        edges = linspace(xmin, xmax, nBins+1); %Range for the plot split in nBins
        xmid  = 0.5*(edges(1:end-1) + edges(2:end)); %Half of the bin (Example: if edges =[0.3, 0.5, 0.7], xmid=[0.4, 0.6]

        %% --- 3) Calcular Pss(x) y U(x) por condición ---
        U      = struct();
        deltaU = zeros(numel(subVars),1);

        for k = 1:numel(subVars)
            % Juntar todos los Mean de todas las células de esta condicion
            % (fixed, living, fccp, etc)
            all_means = [];
            for i = 1:numel(cellFields{k}) %todas las celulas
                vals = celulas{j,k}.(cellFields{k}{i}){:}.Mean;
                all_means = [all_means; vals(:)];
            end

            if isempty(all_means)
                warning('Sin datos en %s - %s, se omite.', ...
                        topFields{j}, subVars{k});
                U.(subVars{k}) = NaN(size(xmid));
                deltaU(k) = NaN;
                continue;
            end

            % PDF estacionaria
            P = histcounts(all_means, edges, 'Normalization','pdf'); %"histograma" sin grafica
            P = max(P, 1e-8);          % Is an array with all values AT LEAST 1e-8 to avoid 0. 
            U.(subVars{k}) = -log(P);  % Effective potential per condition (fixed, living, etc). 
            
            % [f, xi] = ksdensity(all_means, xmid); % Kernel Density Estimation
            % P = max(f, 1e-8);
            % U.(subVars{k}) = -log(P);
            % Barrera global simple
            deltaU(k) = max(U.(subVars{k})) - min(U.(subVars{k}));
        end

        %%  --- Plotting ---
       for f=1:1 %Dummy for to colaps it
        % Potential
        figure('Name', sprintf('U(x) - %s', topFields{j}));
        hold on;
        %colors = lines(numel(subVars));
        colors = [0 0 1; 1 0 0;0 1 0]; % distinct colors for each subVar
        leg = gobjects(0);%Array of graphic objects such as plots, legends, histograms, etc. 

        for k = 1:numel(subVars)
            if all(isnan(U.(subVars{k})))
                continue;
            end
            h = plot(xmid, U.(subVars{k}), 'LineWidth', 2,'Color', colors(k,:), 'DisplayName', subVars{k}); %it is used "xmid" to have the central value of the bin, not the border. 
            leg(end+1) = h; %We store the plot to the array. 
        end

        xlabel(topFields{j});
        ylabel('U(x)/KbT');
        title(sprintf('Effective Potential U(x) para %s', topFields{j}));
        grid on;
        if ~isempty(leg)
            legend(leg, 'Location','best');
        end
        hold off;

        % ΔU
        figure('Name', sprintf('Barreras - %s', topFields{j}));
        % Ensure we have as many colors as subVars
        nSub = numel(subVars);
        if size(colors,1) < nSub
            colors = repmat(colors(1,:), nSub, 1);
        end

        % Create bar with one group; set FaceColor to 'flat' so each bar can have its own color
        hBar = bar(1:nSub, deltaU, 0.7, 'FaceColor', 'flat');
        % Assign colors per bar from the colors array
        hBar.CData = colors(1:nSub, :);

        % Axes formatting
        set(gca, 'XTick', 1:nSub, 'XTickLabel', subVars);
        xlabel('Condición');
        ylabel('\Delta U/KbT');
        title(sprintf('Barreras globales de U(x) para %s', topFields{j}));
        grid on;

        % imprimir por consola
        fprintf('=== %s ===\n', topFields{j});
        for k = 1:numel(subVars)
            if ~isnan(deltaU(k))
                fprintf('  %s: ΔU = %.3f\n', subVars{k}, deltaU(k));
            end
        end
        fprintf('\n');

       end
    end
    end
    %% =========================Dynamics===================================

    sub = data.Anisotropy; %Solo trabajamos con anisotropy
    subVars = sub.Properties.VariableNames;     % Fixed, Living, FCCP

    % celulas{1,k} = estructura con cell1, cell2, ...
    celulas    = cell(1,numel(subVars));
    cellFields = cell(1,numel(subVars));       % Cell1, cell2,...

    for k = 1:numel(subVars)
        celulas{1,k} = sub.(subVars{k});
        flds = fieldnames(celulas{1,k});
        isCellField = startsWith(flds, 'cell'); % solo campos tipo "cell1","cell2",...
        cellFields{k} = flds(isCellField);
    end
    all_means=[];
    vals={};
    for k = 1:numel(subVars)
        for i = 1:numel(cellFields{1}) %Todas las celulas. 
                    vals = celulas{k}.(cellFields{k}{i}){:}.Mean; %esto es solo para fixed
                    % "all_means" va a guardar todos los means para de todas
                    % las celulas para fixed y living, para encontrar los
                    % bordes en comun. Esto con fines de la grafica final. 
                    all_means = [all_means; vals(:)];
    
        end
    end
    range_all = range(all_means); %Range of all the data. Max value - min value
    if range_all <= 0
        range_all = 0.02; % mínimo para evitar degeneracias
    end
    xmin = min(all_means) - 0.1*range_all;
    xmax = max(all_means) + 0.1*range_all;
    edges = linspace(xmin, xmax, nBins+1); %Range for the plot split in nBins
    xmid  = 0.5*(edges(1:end-1) + edges(2:end)); %Half of the bin (Example: if edges =[0.3, 0.5, 0.7], xmid=[0.4, 0.6]

    vals={};
    dx={};
    x0={};
    for k = 1:numel(subVars)
       for i = 1:numel(cellFields{k}) %Todas las celulas. 
            vals{k,i} = celulas{1,k}.(cellFields{k}{i}){:}.Mean; %Here we have all the means
            % in columns we have fixed/Living, in the row we have the
            % cells. 
            dx{k,i}=vals{k,i}(2:end)-vals{k,i}(1:end-1); %This stores all the increments in time. 
            x0{k,i}=vals{k,i}(1:end-1); %This is the initial point befote the increment at each frame. 
            
       end
    end

% Recorre los bins definidos por 'edges' y obtiene para cada bin los índices
% de los valores en x0 que caen dentro del intervalo [edges(b), edges(b+1))
% Resultado: idxBins{b}{k,i} es un cell array por bin; dentro hay una cell
% por cada par (k,i) con los índices relativos a x0{k,i}.
nBins = numel(edges)-1;
idxBins = cell(nBins,1);
for b = 1:nBins
    eL = edges(b);
    eR = edges(b+1);
    % Para cada condición k y cada célula i, buscar índices en x0{k,i}
    idxPerCondition = cell(size(x0)); % mismo tamaño que x0 (k,i)
    for k = 1:size(x0,1) %recorrido por todas las condiciones
        for i = 1:size(x0,2) %recorrido por todas las celulas
            xi = x0{k,i}; %punto inicial para la celula i
            if isempty(xi)
                idxPerCondition{k,i} = [];
                continue;
            end
            % Incluimos el límite izquierdo y excluimos el derecho,
            % salvo para el último bin donde incluimos ambos para cubrir xmax.
            if b < nBins
                idx = find(xi >= eL & xi < eR);
            else
                idx = find(xi >= eL & xi <= eR);
            end
            idxPerCondition{k,i} = idx;
        end
    end
    idxBins{b} = idxPerCondition;
end

%% ==================Deriva y difusión=========================== 
for d=1:1
a_cell = cell(numel(subVars), size(x0,2));   % a_cell{k,i}(b)
D_cell = cell(numel(subVars), size(x0,2));   % D_cell{k,i}(b)

for k = 1:numel(subVars)          % recorre condiciones
    for i = 1:numel(cellFields{k})   % recorre células de la condición

        a_cell{k,i} = nan(1, nBins);
        D_cell{k,i} = nan(1, nBins);

        for b = 1:nBins %recorre bins
            idx = idxBins{b}{k,i};   % índices dentro de x0{k,i}

            if isempty(idx) || numel(idx) < 5
                continue;            % poca estadística → dejamos NaN
            end

            dx_bin = dx{k,i}(idx);   % incrementos que salen de ese bin

            % Deriva local: incremento medio / dt
            a_cell{k,i}(b) = mean(dx_bin) / dt; %Esto es por celula y por condicion

            % Difusión local: var(dx)/(2 dt)
            D_cell{k,i}(b) = var(dx_bin, 1) / (2*dt); %Esto es por celula y por condicion
        end

        % Rellenar huecos NaN por interpolación suave
        a_cell{k,i} = fillmissing(a_cell{k,i}, 'linear', 'EndValues', 'nearest');
        D_cell{k,i} = fillmissing(D_cell{k,i}, 'linear', 'EndValues', 'nearest');
        D_cell{k,i}(D_cell{k,i} <= 0 | ~isfinite(D_cell{k,i})) = eps;
    end
end
end
%% ===========================Flujo==================================

for d=1:1
    %We compute probability
    P=cell(numel(subVars), size(x0,2));
    for k = 1:numel(subVars)          % Loop over conditions
        for i = 1:numel(cellFields{k})   % Loop over cells
            anisotropy=celulas{1,k}.(cellFields{k}{i}){:}.Mean;
            P{k,i}=histcounts(anisotropy,edges,"Normalization","pdf");
        end
    end
    
    %Flux
    for k = 1:size(P,1)          % condition
        for i = 1:size(P,2)      % cell
            if isempty(P{k,i}) || isempty(a_cell{k,i}) || isempty(D_cell{k,i})
                J_cell{k,i} = [];
                continue;
            end
    
            DP = D_cell{k,i} .* P{k,i};
            J_cell{k,i} = a_cell{k,i} .* P{k,i} - gradient(DP, xmid);%main equation
            %J_cell{k,i}=smoothdata(J_cell{k,i}, 'gaussian', 4);
        end
    end
end

    %Grafica de flujo
    for f=1:1 %Dummy for to colaps it
        % Potential
        figure;
        colors = [0 0 1; 1 0 0;0 1 0]; % distinct colors for each subVar
        leg = gobjects(0);%Array of graphic objects such as plots, legends, histograms, etc.      
        legendHandles = gobjects(1, numel(subVars));
        legendNames   = subVars; 
        xaxis=xmid;
            for k = 1:numel(subVars)
                for i = 1:numel(cellFields{k})
                    yaxis=J_cell{k,i};
                    if k== 1
                        h=plot(xaxis,yaxis,'Color',colors(k,:),'LineWidth',1,'LineStyle','--','Marker','square','DisplayName',subVars{k});
                    elseif k==2
                        h=plot(xaxis,yaxis,'Color',colors(k,:),'LineWidth',1,'LineStyle','--','Marker','*','DisplayName',subVars{k});
                    else
                        h=plot(xaxis,yaxis,'Color',colors(k,:),'LineWidth',1,'LineStyle','--','Marker','*','DisplayName',subVars{k});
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
            title('Probability flux');
            xlabel('Anisotropy','FontSize',14);
            ylabel(' value (A.U.)',"FontSize",14);
            legend(legendHandles, 'Location', 'best');
    end
    
    %% =====================EPR=============================
    for f=1:1 %Dummy for to colaps it 

        % Inicialización de estructuras para EPR
        EPR_cell = cell(numel(subVars), size(x0,2)); % EPR por célula
        EPR_cond = nan(numel(subVars), 1);           % EPR promedio por condición
        
        % Parámetro de regularización para evitar divisiones por cero
        epsilon = 1e-12; 
        dx_bins = diff(edges); 
        
        for k = 1:numel(subVars)
            EPR_temp = []; % Almacena EPR de cada célula en esta condición
            for i = 1:numel(cellFields{k})
                % Comprobar que los datos existan
                if isempty(J_cell{k,i}) || isempty(D_cell{k,i}) || isempty(P{k,i})
                    continue;
                end
                
                % Cálculo de la tasa de producción de entropía (EPR)
                % J^2 / (D * P)
                %J and D are per bin
                EPR_bins = (J_cell{k,i}.^2) ./ (D_cell{k,i} .* (P{k,i} + epsilon));
                
                % Integración numérica (sumatoria por todos los bins)
                EPR_cell{k,i} = sum(EPR_bins .* dx_bins, 'omitnan');
                EPR_temp = [EPR_temp; EPR_cell{k,i}];%vector con todos los valores EPR para una condicion
            end
            
            % Promedio de la condición
            EPR_cond(k) = mean(EPR_temp, 'omitnan');
        end
        
        % Mostrar resultados
        fprintf('Resultados de Producción de Entropía (EPR):\n');
        for k = 1:numel(subVars)
            fprintf('Condición %s: %.4f\n', subVars{k}, EPR_cond(k));
        end
        
        % Opcional: Gráfica de comparación
        figure;
        bar(EPR_cond);
        set(gca, 'XTickLabel', subVars);
        ylabel('EPR Total (A.U.)');
        title('Costo Termodinámico por Condición');
        grid on;

    end


    %% ==================Flujo Promedio===============================
    Jcond = cell(numel(subVars), 1);
    for k = 1:size(J_cell,1)
        Jmat = [];
        for i = 1:size(J_cell,2)
            if ~isempty(J_cell{k,i})
                Jmat = [Jmat; J_cell{k,i}];
            end
        end
        Jcond{k} = mean(Jmat, 1, 'omitnan');
    end

    %Grafica de flujo promedio
    for f=1:1 %Dummy for to colaps it
        % Potential
        figure;
        colors = [0 0 1; 1 0 0;0 1 0]; % distinct colors for each subVar
        leg = gobjects(0);%Array of graphic objects such as plots, legends, histograms, etc.      
        legendHandles = gobjects(1, numel(subVars));
        legendNames  = subVars; 
        xaxis=xmid;
        for k = 1:numel(subVars)
            yaxis=Jcond{k};
            if k== 1
                h=plot(xaxis,yaxis,'Color',colors(k,:),'LineWidth',1,'LineStyle','--','Marker','square','DisplayName',subVars{k});
            elseif k==2
                h=plot(xaxis,yaxis,'Color',colors(k,:),'LineWidth',1,'LineStyle','--','Marker','*','DisplayName',subVars{k});
            else
                h=plot(xaxis,yaxis,'Color',colors(k,:),'LineWidth',1,'LineStyle','--','Marker','*','DisplayName',subVars{k});
            end 
            hold on;
           
            legendHandles(k) = h;
       
            set(h, 'HandleVisibility', 'off');  % que no añada entradas nuevas
                   
        end
        grid on; 
        hold off;
        title('Probability flux average');
        xlabel('Anisotropy','FontSize',14);
        ylabel(' value (A.U.)',"FontSize",14);
        legend(legendHandles, 'Location', 'best');


    end

    

    %% ==============================flujo temporal=============================00
    N_frames=numel(data.Anisotropy.Living.cell1{:}.Frame); %Total number of frames 
    WinSize=4; %Frames to be considered in the windows
    N_step=1; %Frames to move forward in each loop
    N_Window=floor((N_frames - WinSize)/N_step) + 1; %Total number of windows
    
    %All variables for different windows
    a_cell_w  = cell(numel(subVars), size(x0,2),N_Window);   
    D_cell_w  = cell(numel(subVars), size(x0,2),N_Window);   
    P_w      = cell(numel(subVars), size(x0,2), N_Window);
    J_cell_w = cell(numel(subVars), size(x0,2), N_Window);


    for j = 1:numel(subVars)   % condicion
        for k = 1:numel(cellFields{j})   % celula
            
            % Serie completa de anisotropia de esta celula
            anisotropy_all = celulas{1,j}.(cellFields{j}{k}){:}.Mean;
           
            
            for w = 1:N_Window   % Temporal window
                
                % Anisotropy Window indexes (checked and it's correct)
                idx_start = (w-1)*N_step + 1;
                idx_end   = idx_start + WinSize - 1;
                
                % Anisotropy in a specifific range
                anisotropy_win = anisotropy_all(idx_start:idx_end);
                
                % Si anisotropy_win tiene WinSize puntos, dx tiene WinSize-1
                dx_win = diff(anisotropy_win);
                x0_win = anisotropy_win(1:end-1);
                
                % We initialize this variables per window
                a_local = nan(1, nBins);
                D_local = nan(1, nBins);
                
                % Window probability
                P_local = histcounts(anisotropy_win, edges, 'Normalization', 'pdf');
                
                % Binado local
                for b = 1:nBins
                    idx_bin = find(x0_win >= edges(b) & x0_win < edges(b+1));
                    
                    if isempty(idx_bin)% || %numel(idx_bin) < 3
                        continue;
                    end
                    
                    dx_bin = dx_win(idx_bin);
                    
                    % Deriva local
                    a_local(b) = mean(dx_bin) / dt;
                    
                    % Difusion local
                    D_local(b) = var(dx_bin, 1) / (2*dt);
                end
                
                % Interpolacion de huecos
                a_local = fillmissing(a_local, 'linear', 'EndValues', 'nearest');
                D_local = fillmissing(D_local, 'linear', 'EndValues', 'nearest');
                D_local(D_local <= 0 | ~isfinite(D_local)) = eps;
                
                % Guardar
                a_cell_w{j,k,w} = a_local;
                D_cell_w{j,k,w} = D_local;
                P_w{j,k,w}      = P_local;
                
                % Construccion del flujo temporal
                DP_local = D_local .* P_local;
                J_cell_w{j,k,w} = a_local .* P_local - gradient(DP_local, xmid);
            end
        end
    end



        %% =====================Promedio del flujo temporal por condicion==========
    for f=1:1
    nCond = numel(subVars);
    
    % Suponiendo que ya tienes J_cell_w{j,k,w} calculado
    % J_cell_w: {condicion, celula, ventana} -> vector 1 x nBins
    
    J_mean_cond = cell(nCond,1);
    J_std_cond  = cell(nCond,1);
    J_sem_cond  = cell(nCond,1);
    
    for j = 1:nCond
        nCell = numel(cellFields{j});
    
        J_stack = nan(nCell, N_Window, nBins);
    
        for k = 1:nCell
            for w = 1:N_Window
                if isempty(J_cell_w{j,k,w})
                    continue;
                end
                %Reducimos la dimension de condicion.
                J_stack(k,w,:) = J_cell_w{j,k,w};
            end
        end
    
        % Promedio sobre celdulas, manteniendo la ventana temporal y el bin
        J_mean_cond{j} = squeeze(mean(J_stack, 1, 'omitnan'));
        J_std_cond{j}  = squeeze(std(J_stack,  0, 1, 'omitnan'));
        J_sem_cond{j}  = J_std_cond{j} ./ sqrt(sum(~isnan(J_stack(:,1,1)), 1));
    end
    end
    %% ===========Plotting temporal flux=======================
    % 1. Calcular el centro temporal de cada ventana (tiempo real en frames)
    for f=1:1
    time_w = nan(N_Window, 1);
    for w = 1:N_Window
        idx_start = (w-1)*N_step + 1;
        time_w(w) = idx_start + (WinSize - 1) / 2;
    end
    
    % 2. Graficar promedio por condicion usando el tiempo real
    for j = 1:nCond
        figure('Color', 'w');
    
        % imagesc acepta un vector para los ejes: imagesc(x_axis, y_axis, data)
        imagesc(xmid, time_w, J_mean_cond{j});
    
        % Configuración de ejes
        set(gca, 'YDir', 'normal'); % Asegura que el tiempo crezca hacia arriba
        colorbar;
        xlabel('Anisotropía (x)');
        ylabel('Tiempo (Frames)');
        title(['Flujo temporal promedio: ' subVars{j}]);
    
        % Opcional: línea de corte para ver un frame específico
        % plot(xmid, J_mean_cond{j}(w,:), ...)
    end
    end
    %% ==============EPR local en tiempo: epr(x,t) = J(x,t)^2 / (D(x,t)*P(x,t))===========
    for f=1:1
    nCond = numel(subVars);
    
    % EPR local por celula y ventana
    EPRx_cell_w = cell(nCond, size(x0,2), N_Window);
    
    for j = 1:nCond
        for k = 1:numel(cellFields{j})
            for w = 1:N_Window
    
                if isempty(J_cell_w{j,k,w}) || isempty(D_cell_w{j,k,w}) || isempty(P_w{j,k,w})
                    EPRx_cell_w{j,k,w} = nan(1,nBins);
                    continue;
                end
    
                Jloc = J_cell_w{j,k,w};
                Dloc = D_cell_w{j,k,w};
                Ploc = P_w{j,k,w};
    
                denom = Dloc .* Ploc;
                denom(~isfinite(denom) | denom <= 1e-12) = 1e-12;
    
                EPRx_cell_w{j,k,w} = (Jloc.^2) ./ denom;
            end
        end
    end
    end
    
    %% ==============Promedio entre celulas por condicion==============
    EPRx_mean_cond = cell(nCond,1);
    
    for j = 1:nCond
        nCell = numel(cellFields{j});
        EPR_stack = nan(nCell, N_Window, nBins);
    
        for k = 1:nCell
            for w = 1:N_Window
                %reducimos una dimesion (de condicion)
                EPR_stack(k,w,:) = EPRx_cell_w{j,k,w};
            end
        end
    
        % promedio sobre celulas
        EPRx_mean_cond{j} = squeeze(mean(EPR_stack, 1, 'omitnan'));  
        % tamaño: N_Window x nBins
    end
    
    %% Graficar mapa de calor de EPR local promedio por condicion
    for j = 1:nCond
        figure('Color','w');
    
        imagesc(xmid, time_w, EPRx_mean_cond{j});
        set(gca, 'YDir', 'normal');
        colorbar;
    
        xlabel('Anisotropy');
        ylabel('Time (frames)');
        title(['Local EPR heatmap - ' subVars{j}]);
    
        colormap(turbo);
    end
    %% EPR total por ventana a partir del mapa local
    dx_bin = mean(diff(xmid));
    
    EPR_total_cond = cell(nCond,1);
    
    for j = 1:nCond
        EPR_total_cond{j} = sum(EPRx_mean_cond{j}, 2, 'omitnan') * dx_bin;
    end
    
    %% Graficar EPR total vs tiempo
    figure('Color','w'); hold on;
    
    for j = 1:nCond
        plot(time_w, EPR_total_cond{j}, 'LineWidth', 2, 'DisplayName', subVars{j});
    end
    
    xlabel('Time (frames)');
    ylabel('Total EPR');
    title('Temporal entropy production rate');
    legend('Location','best');
    grid on;

end



%% Functions


function [celulas_row, cellFields] = buildCellsAndFields(data, topField)
    sub     = data.(topField);
    subVars = sub.Properties.VariableNames;   % Fixed, Living, FCCP, ...
    
    celulas_row = cell(1, numel(subVars));
    cellFields  = cell(1, numel(subVars));
    
    for k = 1:numel(subVars)
        celulas_row{1,k} = data.(topField).(subVars{k});
        flds             = fieldnames(celulas_row{1,k});
        isCellField      = startsWith(flds, 'cell'); % "cell1","cell2",...
        cellFields{k}    = flds(isCellField);
    end
end

function [all_means, edges, xmid] = computeCommonEdges(celulas_row, cellFields, nBins)
    all_means = [];
    for k = 1:numel(cellFields)
        for i = 1:numel(cellFields{k})
            vals      = celulas_row{1,k}.(cellFields{k}{i}){:}.Mean;
            all_means = [all_means; vals(:)];
        end
    end
    
    if isempty(all_means)
        edges = [];
        xmid  = [];
        return;
    end
    
    range_all = range(all_means);  % Max - Min
    if range_all <= 0
        range_all = 0.02;          % mínimo para evitar degeneracias
    end
    xmin  = min(all_means) - 0.1*range_all;
    xmax  = max(all_means) + 0.1*range_all;
    edges = linspace(xmin, xmax, nBins+1);      % nBins bins reales
    xmid  = 0.5*(edges(1:end-1) + edges(2:end));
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

