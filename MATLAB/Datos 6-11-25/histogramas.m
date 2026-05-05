function histogramas(data)
% HISTOGRAMAS  Generate KDE-smoothed PDF curves for Anisotropy and MSD data.
%
%   HISTOGRAMAS(data) takes a structured data variable containing top-level
%   fields (e.g., 'Anisotropy', 'MSD') and sub-variables (e.g., 'Fixed',
%   'Living', 'FCCP'). It produces four figures:
%     1. KDE curves of all frames per top field (PDF, per condition)
%     2. KDE curves of per-cell means (PDF, per condition)
%     3. KDE curves of Skew values per frame (Anisotropy only)
%     4. KDE curves of Kurt values per frame (Anisotropy only)
%
%   INPUT
%     data  - struct with fields matching top-level metrics. Each field
%             contains a table whose variables are experimental conditions,
%             and each condition holds per-cell data with sub-fields
%             prefixed by 'cell'.
%
%   NOTES
%     - Colors are assigned per sub-variable in the order: blue, red, green.
%     - Shaded area under each KDE curve uses 15% alpha fill.
%     - To extend Skew/Kurt plots to MSD, change `1:1` to `1:numel(topFields)`.
%     - ksdensity uses a Gaussian kernel with automatic bandwidth selection.
%
%   See also: ksdensity, fill, fieldnames

% -------------------------------------------------------------------------
% Section 1 — Initialise variable containers
% -------------------------------------------------------------------------

    topFields = fieldnames(data);   % Top-level metric names (e.g., Anisotropy, MSD)

    % Retrieve sub-variable names from the last top-level field
    for i = 1:numel(topFields)
        sub     = data.(topFields{i});
        subVars = sub.Properties.VariableNames; % Condition names: Fixed, Living, FCCP, ...
    end

    % Preallocate cell arrays for field names and data storage
    cellFields = cell(1, numel(subVars));                   % Cell-prefixed field names per condition
    celulas    = cell(numel(topFields), numel(subVars));    % Raw data indexed by [metric, condition]

    colors = [0 0 1;   % Blue  — condition 1
              1 0 0;   % Red   — condition 2
              0 1 0];  % Green — condition 3

    nPoints = 512;     % Number of evaluation points for ksdensity

% -------------------------------------------------------------------------
% Section 2 — Populate celulas and cellFields from data struct
% -------------------------------------------------------------------------

    for j = 1:numel(topFields)
        for k = 1:numel(subVars)

            celulas{j,k} = data.(topFields{j}).(subVars{k});   % Store table for metric j, condition k

            flds          = fieldnames(celulas{j,k});
            isCellField   = startsWith(flds, 'cell');
            cellFields{k} = flds(isCellField);                 % Keep only 'cell*' fields for condition k

        end
    end

% -------------------------------------------------------------------------
% Section 3 — Figure 1: Per-frame KDE curves for each top-level metric
% -------------------------------------------------------------------------

    for j = 1:numel(topFields)

        figure
        hold on

        for k = 1:numel(subVars)

            % Concatenate Mean values across all cells for this condition
            allFrameData = [];
            for i = 1:numel(cellFields{k})
                allFrameData = [allFrameData; celulas{j, k}.(cellFields{k}{i}){:}.Mean];
            end

            % Compute KDE
            [f, xi] = ksdensity(allFrameData, 'NumPoints', nPoints);

            % Shaded fill under the curve
            fill(xi, f, colors(k,:), 'FaceAlpha', 0.15, 'EdgeColor', 'none');

            % Solid KDE line
            plot(xi, f, 'Color', colors(k,:), 'LineWidth', 2);

        end

        title(['KDE of ', topFields{j}, ' (PDF) — all frames']);
        xlabel(topFields{j});
        ylabel('Density');
        grid on

        % Colour-matched legend via invisible patches
        for kk = 1:numel(subVars)
            lh(kk) = patch(NaN, NaN, colors(kk,:), 'Visible', 'off');
        end
        legend(lh, subVars, 'Interpreter', 'none');
        hold off

    end

% -------------------------------------------------------------------------
% Section 4 — Figure 2: Per-cell mean KDE curves for each top-level metric
% -------------------------------------------------------------------------

    for j = 1:numel(topFields)

        figure
        hold on

        for k = 1:numel(subVars)

            % Compute per-cell mean and aggregate
            allMeans = zeros(1, numel(cellFields{k}));
            for i = 1:numel(cellFields{k})
                dataToPlot  = celulas{j, k}.(cellFields{k}{i}){:}.Mean;
                allMeans(i) = mean(dataToPlot);
            end

            % Compute KDE (requires at least 2 points)
            if numel(allMeans) > 1
                [f, xi] = ksdensity(allMeans, 'NumPoints', nPoints);
                fill(xi, f, colors(k,:), 'FaceAlpha', 0.15, 'EdgeColor', 'none');
                plot(xi, f, 'Color', colors(k,:), 'LineWidth', 2);
            else
                % Fallback: single point — draw a vertical line
                xline(allMeans, 'Color', colors(k,:), 'LineWidth', 2, ...
                      'Label', subVars{k}, 'Interpreter', 'none');
            end

        end

        title(['KDE of ', topFields{j}, ' (PDF) — per-cell means']);
        xlabel(topFields{j});
        ylabel('Density');
        grid on

        for kk = 1:numel(subVars)
            lh(kk) = patch(NaN, NaN, colors(kk,:), 'Visible', 'off');
        end
        legend(lh, subVars, 'Interpreter', 'none');
        hold off

    end

% -------------------------------------------------------------------------
% Section 5 — Figure 3: Per-frame Skew KDE (Anisotropy only)
%   NOTE: Change `1:1` to `1:numel(topFields)` to include MSD.
% -------------------------------------------------------------------------

    for j = 1:1

        figure
        hold on

        for k = 1:numel(subVars)

            allSkew = [];
            for i = 1:numel(cellFields{k})
                allSkew = [allSkew; celulas{j, k}.(cellFields{k}{i}){:}.Skew];
            end

            [f, xi] = ksdensity(allSkew, 'NumPoints', nPoints);
            fill(xi, f, colors(k,:), 'FaceAlpha', 0.15, 'EdgeColor', 'none');
            plot(xi, f, 'Color', colors(k,:), 'LineWidth', 2);

        end

        title('KDE of Skew (PDF) — per frame');
        xlabel('Skew');
        ylabel('Density');
        grid on

        for kk = 1:numel(subVars)
            lh(kk) = patch(NaN, NaN, colors(kk,:), 'Visible', 'off');
        end
        legend(lh, subVars, 'Interpreter', 'none');
        hold off

    end

% -------------------------------------------------------------------------
% Section 6 — Figure 4: Per-frame Kurt KDE (Anisotropy only)
%   NOTE: Change `1:1` to `1:numel(topFields)` to include MSD.
% -------------------------------------------------------------------------

    for j = 1:1

        figure
        hold on

        for k = 1:numel(subVars)

            allKurt = [];
            for i = 1:numel(cellFields{k})
                allKurt = [allKurt; celulas{j, k}.(cellFields{k}{i}){:}.Kurt];
            end

            [f, xi] = ksdensity(allKurt, 'NumPoints', nPoints);
            fill(xi, f, colors(k,:), 'FaceAlpha', 0.15, 'EdgeColor', 'none');
            plot(xi, f, 'Color', colors(k,:), 'LineWidth', 2);

        end

        title('KDE of Kurt (PDF) — per frame');
        xlabel('Kurt');
        ylabel('Density');
        grid on

        for kk = 1:numel(subVars)
            lh(kk) = patch(NaN, NaN, colors(kk,:), 'Visible', 'off');
        end
        legend(lh, subVars, 'Interpreter', 'none');
        hold off

    end

end