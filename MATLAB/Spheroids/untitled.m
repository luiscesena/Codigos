img = double(imread('cell1_DiffSquared_Average_j10.tif'));

% =============================================
%  PREPROCESAMIENTO (compartido por ambas figuras)
% =============================================

% Máscara para excluir píxeles cero (fondo)
mask = img > 0;

% Transformación logarítmica
img_log = img;
img_log(mask)  = log(img(mask));
img_log(~mask) = NaN;

% Normalización por percentiles (píxeles válidos)
valid  = img_log(mask);
p_low  = prctile(valid, 2);
p_high = prctile(valid, 99);

img_norm = (img_log - p_low) / (p_high - p_low);
img_norm = max(0, min(1, img_norm));
img_norm(~mask) = 0;

% Suavizado suave
img_smooth = imgaussfilt(img_norm, 1.0);

% =============================================
%  FIGURA 1 — Escala de grises (sin filtro log)
% =============================================

% Normalización lineal simple para grayscale
img_gray = (img - min(img(:))) / (max(img(:)) - min(img(:)));

figure('Color','white','Position',[100 100 1300 620]);

subplot(1,2,1);
imagesc(img_gray);
colormap(gca, 'gray');
cb1 = colorbar;
cb1.Label.String = 'Intensidad normalizada (lineal)';
cb1.Label.FontSize = 11;
axis image off;
title('Sin filtro – Grayscale (lineal)', 'FontSize', 13, 'FontWeight', 'bold');

% =============================================
%  FIGURA 2 — Log-scaled + colormap 'hot'
% =============================================

subplot(1,2,2);
imagesc(img_smooth);
colormap(gca, 'hot');
cb2 = colorbar;
cb2.Label.String = 'log(D_{sq}) – normalizado';
cb2.Label.FontSize = 11;
axis image off;
title('Log-scaled + CLAHE suave – Hot colormap', 'FontSize', 13, 'FontWeight', 'bold');

% =============================================
%  GUARDAR FIGURA COMPARATIVA
% =============================================
exportgraphics(gcf, 'cell1_comparison.tif', 'Resolution', 300);
fprintf('Figura comparativa guardada: cell1_comparison.tif\n');

% =============================================
%  GUARDAR TAMBIÉN POR SEPARADO (para publicación)
% =============================================

% Grayscale sola
figure('Color','white','Position',[100 100 620 620]);
imagesc(img_gray);
colormap(gca, 'gray');
colorbar; axis image off;
title('cell1 – Grayscale (sin filtro)', 'FontSize', 13, 'FontWeight', 'bold');
exportgraphics(gcf, 'cell1_grayscale.tif', 'Resolution', 300);
fprintf('Grayscale guardada: cell1_grayscale.tif\n');

% Hot colormap sola
figure('Color','white','Position',[100 100 620 620]);
imagesc(img_smooth);
colormap(gca, 'gray');
colorbar; axis image off;
title('cell1 – DiffSquared Average (log-hot)', 'FontSize', 13, 'FontWeight', 'bold');
exportgraphics(gcf, 'cell1_hot.tif', 'Resolution', 300);
fprintf('Hot colormap guardada: cell1_hot.tif\n');