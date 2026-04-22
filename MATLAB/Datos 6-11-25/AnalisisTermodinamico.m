function AnalisisTermodinamico(data)
    K_b=1.380649e-23; %Constante de boltzman 
    dt=5; %segs
    topFields = fieldnames(data);   %{'Anisotropy','MSD'}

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

        nBins = 80;
        range_all = range(all_means); %Range of all the data. Max value - min value
        if range_all <= 0
            range_all = 0.02; % mínimo para evitar degeneracias
        end
        xmin = min(all_means) - 0.1*range_all;
        xmax = max(all_means) + 0.1*range_all;
        edges = linspace(xmin, xmax, nBins); %Range for the plot split in nBins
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
     %% Dynamics.

    sub = data.(topFields{j});
    subVars = sub.Properties.VariableNames;     % Fixed, Living, FCCP

    % celulas{j,k} = estructura con cell1, cell2, ...
    celulas    = cell(1, numel(subVars));
    cellFields = cell(1, numel(subVars));       % Cell1, cell2,...

    for k = 1:numel(subVars)
        celulas{1,k} = data.(topFields{1}).(subVars{k});
        flds = fieldnames(celulas{1,k});
        isCellField = startsWith(flds, 'cell'); % solo campos tipo "cell1","cell2",...
        cellFields{k} = flds(isCellField);
    end
    for i = 1:numel(cellFields{1}) %Todas las celulas. 
                vals = celulas{1,1}.(cellFields{1}{i}){:}.Mean; %esto es solo para living
                % "all_means" va a guardar todos los means para de todas
                % las celulas para fixed y living, para encontrar los
                % bordes en comun. Esto con fines de la grafica final. 
                all_means = [all_means; vals(:)];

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
            xi = x0{k,i}; %punto inicial por celula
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

%% Deriva y difusión
a_cell = cell(numel(subVars), size(x0,2));   % a_cell{k,i}(b)
D_cell = cell(numel(subVars), size(x0,2));   % D_cell{k,i}(b)

for k = 1:numel(subVars)          % recorre condiciones
    for i = 1:numel(cellFields{k})   % recorre células de la condición

        a_cell{k,i} = nan(1, nBins);
        D_cell{k,i} = nan(1, nBins);

        for b = 1:nBins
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
%% Flujo


%Calculamos probabilidad
P=cell(numel(subVars), size(x0,2));
for k = 1:numel(subVars)          % recorre condiciones
    for i = 1:numel(cellFields{k})   % recorre células de la condición
        anisotropy=celulas{1,k}.(cellFields{k}{i}){:}.Mean;
        P{k,i}=histcounts(anisotropy,edges,"Normalization","pdf");
    end
end

%Construccion del flujo
for k = 1:size(P,1)          % condición
    for i = 1:size(P,2)      % célula
        if isempty(P{k,i}) || isempty(a_cell{k,i}) || isempty(D_cell{k,i})
            J_cell{k,i} = [];
            continue;
        end

        DP = D_cell{k,i} .* P{k,i};
        J_cell{k,i} = a_cell{k,i} .* P{k,i} - gradient(DP, xmid);
    end
end
end