clear all 

% 1. Cargar y ajustar contraste (como definimos antes)
img_original = im2double(imread('cell1_DiffSquared_Average_j10.tif'));
% 2. Aplicar el procesamiento de contraste y reducción de ruido
img_mejorada = imadjust(img_original, stretchlim(img_original, [0.01 0.99]), []);
img_mejorada = medfilt2(img_mejorada, [3 3]);


% 3. Mostrar el antes y el después de forma intuitiva
figure('Name', 'Comparación de Calidad de Imagen');
imshowpair(img_original, img_mejorada, 'montage');
title('Original (Izquierda) vs Mejorada (Derecha)');

% 4. Guardar resultado final con alta fidelidad (sin pérdida)
imwrite(img_mejorada, 'imagen_final_mejorada.tif', ...
    'Compression', 'lzw', ...
    'WriteMode', 'overwrite');

fprintf('Proceso completado. La imagen se ha guardado como "imagen_final_mejorada.tif".\n');