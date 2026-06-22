img = im2double(imread('cell1_DiffSquared_Average_j10.tif'));

% Mejor denoising (Código 2) — preserva bordes
img_denoise = imnlmfilt(img);

% Mejor stretch (Código 3) — guarda con LZW
img_mejorada = imadjust(img_denoise, stretchlim(img_denoise, [0.005 0.995]), []);

% Mejor visualización (Código 2)
figure('Name', 'Original vs Mejorada');
imshowpair(img, img_mejorada, 'montage');
title('Original (Izquierda) vs Mejorada (Derecha)');



% Con gray
subplot(1,3,1);
imagesc(img_mejorada);          % imagesc solo escala el display, no los datos
colormap(gca, 'flag');
axis image off; colorbar;
title('flag')

% Con hot
subplot(1,3,2);
imagesc(img_mejorada);
colormap(gca, 'abyss');
axis image off; colorbar;
title('abyss');

% Con parula
subplot(1,3,3);
imagesc(img_mejorada);
colormap(gca, 'nebula');
axis image off; colorbar;
title('nebula');
% Mejor guardado (Código 3)
imwrite(img_mejorada, 'imagen_final_mejorada.tif', ...
    'Compression', 'lzw', 'WriteMode', 'overwrite');
fprintf('Guardado completado.\n');