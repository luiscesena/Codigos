% File: smart_fit_csv_autocoeffs.m

% --- STEP 1: Load CSV ---
[file, path] = uigetfile('*.csv', 'Select a CSV data file');
if isequal(file, 0)
    error('No file selected. Script terminated.');
end
data = readtable(fullfile(path, file));

% --- STEP 2: Select columns ---
disp('Available columns:');
disp(data.Properties.VariableNames);
x_col = input('Enter X column name or index: ', 's');
y_col = input('Enter Y column name or index: ', 's');

if isnan(str2double(x_col))
    x = data.(x_col);
else
    x = data{:, str2double(x_col)};
end
if isnan(str2double(y_col))
    y = data.(y_col);
else
    y = data{:, str2double(y_col)};
end

% --- STEP 3: Clean Data ---
validIdx = ~(isnan(x) | isnan(y) | isinf(x) | isinf(y));
x = x(validIdx);
y = y(validIdx);

% --- STEP 4: Define models (expression + rough initial guesses) ---
models = {
    % struct('name', 'Linear', ...
    %        'expr', 'a*x + b', ...
    %        'start', [1, mean(y)])
    struct('name', 'Exponential', ...
           'expr', 'a*exp(b*x)', ...
           'start', [max(y), -1/mean(abs(x)+eps)])
    % struct('name', 'PowerLaw', ...
    %        'expr', 'a*x^b', ...
    %        'start', [mean(y)/(mean(x)^1), 1])
};

bestFit = struct('model', 'None', 'fitresult', [], 'gof', struct('rsquare', -Inf));

% --- STEP 5: Fit all models robustly with auto-coefficient assignment ---
for i = 1:numel(models)
    m = models{i};

    % Skip invalid data for exp/power
    if any(strcmp(m.name, {'Exponential', 'PowerLaw'})) && any(x <= 0)
        fprintf('Skipping %s model (invalid x ≤ 0)\n', m.name);
        continue;
    end

    try
        ftype = fittype(m.expr, 'independent', 'x');

        % Auto-match StartPoints to coefficient count
        coeffs = coeffnames(ftype);
        ncoeff = numel(coeffs);
        if numel(m.start) ~= ncoeff
            m.start = ones(1, ncoeff);
        end

        [fitresult, gof] = fit(x, y, ftype, 'StartPoint', m.start);
        fprintf('✅ %-10s fit OK | R² = %.4f\n', m.name, gof.rsquare);

        if gof.rsquare > bestFit.gof.rsquare
            bestFit.model = m.name;
            bestFit.fitresult = fitresult;
            bestFit.gof = gof;
        end
    catch ME
        fprintf('❌ %-10s failed: %s\n', m.name, ME.message);
    end
end

% --- STEP 6: Fallback if no fit succeeded ---
if isempty(bestFit.fitresult) || ~isa(bestFit.fitresult, 'cfit')
    warning('No valid fit found. Falling back to simple linear regression.');
    [p, S] = polyfit(x, y, 1);
    y_fit = polyval(p, x);
    figure;
    plot(x, y, 'bo'); hold on;
    plot(x, y_fit, 'r-', 'LineWidth', 1.5);
    xlabel('X'); ylabel('Y');
    title('Fallback: Linear Regression');
    legend('Data', 'Linear Fit');
    grid on;
    fprintf('Fallback linear parameters: slope=%.4f, intercept=%.4f\n', p(1), p(2));
    return;
end

% --- STEP 7: Plot Best Fit ---
figure;
scatter(x, y, 40, 'filled'); hold on;

x_fit = linspace(min(x), max(x), 200);
y_fit = feval(bestFit.fitresult, x_fit);
plot(x_fit, y_fit, 'r-', 'LineWidth', 1.5);

xlabel('X');
ylabel('Y');
title(['Best Fit: ', bestFit.model]);
legend('Data', bestFit.model, 'Location', 'best');
grid on;

% --- STEP 8: Display Results ---
disp('-----------------------------------');
fprintf('Best model: %s\n', bestFit.model);
disp('Parameters:');
coeff_vals = coeffvalues(bestFit.fitresult);
disp(coeff_vals);
fprintf('R² = %.4f\n', bestFit.gof.rsquare);
disp('-----------------------------------');

% --- STEP 9: Create on-plot annotation ---
% Build formatted equation string
coeffs = coeffnames(bestFit.fitresult);
eq_str = sprintf('%s: ', bestFit.model);
for i = 1:numel(coeffs)
    eq_str = sprintf('%s%s = %.4g; ', eq_str, coeffs{i}, coeff_vals(i));
end
eq_str = sprintf('%sR² = %.4f', eq_str, bestFit.gof.rsquare);

% Display as annotation textbox
annotation('textbox', [0.15, 0.75, 0.3, 0.15], ...
           'String', eq_str, ...
           'FitBoxToText', 'on', ...
           'BackgroundColor', [1 1 1 0.7], ...
           'EdgeColor', 'k', ...
           'FontSize', 9);