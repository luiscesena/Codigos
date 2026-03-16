%% Titles
Title1 = 'Cell 7 Live STD Anisotropy';
Title2 = 'Cell 1 fix STD Anisotropy';

%% Image loading
[file1, path1] = uigetfile('*.tif', 'Select the first TIFF image');
if isequal(file1, 0)
    disp('No image 1 selected.');
    return;
end
I1 = imread(fullfile(path1, file1));

[file2, path2] = uigetfile('*.tif', 'Select the second TIFF image');
if isequal(file2, 0)
    disp('No image 2 selected.');
    return;
end
I2 = imread(fullfile(path2, file2));

% Convert to grayscale if RGB
if size(I1, 3) == 3
    I1 = rgb2gray(I1);
end
if size(I2, 3) == 3
    I2 = rgb2gray(I2);
end

I1 = double(I1);
I2 = double(I2);

%% Compute global intensity range (for fair comparison)
minGlobal = double(min([min(I1(:)), min(I2(:))]));
maxGlobal = double(max([max(I1(:)), max(I2(:))]));

%% Display options
LUT = 'hot';             % 'hot','parula','turbo','gray','jet','autumn','bone'
interpType = 'bilinear'; % 'nearest','bilinear'

%% Show both images in one figure
figure('Name', 'Anisotropy Comparison')%, 'Color', 'w');

tiledlayout(1, 2, 'Padding', 'compact', 'TileSpacing', 'compact');

% --- Image 1 ---
nexttile;
imshow(I1, [minGlobal maxGlobal], 'Interpolation', interpType);
colormap(gca, LUT);
title(sprintf('%s\nLUT: %s | Interp: %s', Title1, LUT, interpType), ...
    'Interpreter', 'none', 'FontSize', 11);
axis on; colorbar;

%--- Image 2 ---
nexttile;
imshow(I2, [minGlobal maxGlobal], 'Interpolation', interpType);
colormap(gca, LUT);
title(sprintf('%s\nLUT: %s | Interp: %s', Title2, LUT, interpType), ...
    'Interpreter', 'none', 'FontSize', 11);
axis on; colorbar;

sgtitle('Anisotropy Comparison', 'FontWeight', 'bold', 'FontSize', 13);
