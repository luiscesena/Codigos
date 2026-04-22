// ==BG EXTRACTION WITH FRAME-BY-FRAME SUBTRACTION ===============================================

/*
* Instructions:
* The code subtracts frame N from BG folder to frame N of each cell image.
* It creates a subfolder "Without BG" with the results.
*
* Structure:
*   /datos/imagenes/
*   ├─ Single_Cell_fixed_20points_cell1_1.tif
*   ├─ Single_Cell_fixed_20points_cell1_2.tif
*   ├─ Single_Cell_fixed_20points_cell1_3.tif
*   ├─ Single_Cell_fixed_20points_cell2_1.tif
*   ├─ Single_Cell_fixed_20points_cell2_2.tif
*   └─ ...
*
*   /datos/backgrounds/
*   ├─ Single_Cell_fixed_20points_BG_1.tif
*   ├─ Single_Cell_fixed_20points_BG_2.tif
*   ├─ Single_Cell_fixed_20points_BG_3.tif
*   └─ ...
*
* El script busca archivos que contengan "_BG_" en la carpeta de backgrounds
* Extrae el número después de "_BG_" y lo usa para restar al frame correspondiente
*/

run("Close All");
run("Collect Garbage");

// ----------------------------------------
// Select Folder with Cell Images
// ----------------------------------------
inputDir = getDirectory("Selecciona la carpeta con imágenes de CÉLULAS:");
if (inputDir == "") exit("No seleccionaste carpeta de imágenes.");

// ----------------------------------------
// Select Folder with Background Images
// ----------------------------------------
bgDir = getDirectory("Selecciona la carpeta con imágenes de BACKGROUND:");
if (bgDir == "") exit("No seleccionaste carpeta de backgrounds.");

// ----------------------------------------
// Create output folder "Without BG"
// ----------------------------------------
outputDir = inputDir + "Without BG" + File.separator;
File.makeDirectory(outputDir);

print("========================================");
print("CONFIGURACIÓN");
print("========================================");
print("Carpeta de células: " + inputDir);
print("Carpeta de BG: " + bgDir);
print("Carpeta de salida: " + outputDir);
print("========================================");
print("");

// ----------------------------------------
// Get list of all BG files
// ----------------------------------------
bgFileList = getFileList(bgDir);

// Filter: solo archivos BG (que contengan "_BG_")
bgFiles = newArray();

for (i = 0; i < bgFileList.length; i++) {
    fileName = bgFileList[i];
    print(fileName);
    // Skip subfolders
    if (File.isDirectory(bgDir + fileName)) continue;
    
    // Skip files that are not images
    if (!matches(fileName, ".*\\.(tif|tiff|lsm|png|jpg)$")) continue;
    
    // Keep only BG files (contain "_BG_")
    if (indexOf(fileName, "_BG_") >= 0) {
        bgFiles = Array.concat(bgFiles, fileName);
    }
}

if (bgFiles.length == 0) exit("No se encontraron archivos BG en: " + bgDir);

print("BG encontrados: " + bgFiles.length);
for (i = 0; i < bgFiles.length; i++) {
    print("  ✓ " + bgFiles[i]);
}
print("");

// ----------------------------------------
// Get list of all cell image files
// ----------------------------------------
cellFileList = getFileList(inputDir);

// Filter: solo archivos de imágenes (no carpetas)
cellFiles = newArray();

for (i = 0; i < cellFileList.length; i++) {
    fileName = cellFileList[i];
    
    // Skip subfolders
    if (File.isDirectory(inputDir + fileName)) continue;
    
    // Skip files that are not images
    if (!matches(fileName, ".*\\.(tif|tiff|lsm|png|jpg)$")) continue;
    
    // Skip BG files (they should be in BG folder, but just in case)
    if (indexOf(fileName, "_BG_") >= 0) continue;
    
    cellFiles = Array.concat(cellFiles, fileName);
}

if (cellFiles.length == 0) exit("No se encontraron archivos de células en: " + inputDir);

print("Imágenes de células encontradas: " + cellFiles.length);
for (i = 0; i < cellFiles.length; i++) {
    print("  • " + cellFiles[i]);
}
print("");

// ----------------------------------------
// Create a map of BG frames: frameNumber -> filePath
// ----------------------------------------
bgFrameNumbers = newArray();
bgMap = newArray();

for (i = 0; i < bgFiles.length; i++) {
    bgFileName = bgFiles[i];
    
    // Extract frame number from "_BG_X.tif"
    // Pattern: anything_BG_NUMBER.tif
    bgIdx = indexOf(bgFileName, "_BG_");
    
    if (bgIdx >= 0) {
        // Get text after "_BG_"
        afterBG = substring(bgFileName, bgIdx + 4);  // 4 = length of "_BG_"
        
        // Remove extension
        frameStr = replace(afterBG, "\\..*", "");
        
        // Convert to number
        frameNum = parseInt(frameStr);
        
        print("Mapeando BG Frame " + frameNum + ": " + bgFileName);
        
        bgFrameNumbers = Array.concat(bgFrameNumbers, frameNum);
        bgMap = Array.concat(bgMap, bgDir + bgFileName);
    }
}

print("");
print("========================================");
print("PROCESANDO IMÁGENES");
print("========================================");
print("");

// ----------------------------------------
// Process each cell image
// ----------------------------------------
processedCount = 0;
skippedCount = 0;

for (i = 0; i < cellFiles.length; i++) {
    
    fileName = cellFiles[i];
    filePath = inputDir + fileName;
    
    print("▶ [" + (i+1) + "/" + cellFiles.length + "] " + fileName);
    
    // ----------------------------------------
    // Extract frame number from cell filename
    // ----------------------------------------
    // Find the last underscore
    lastUnderscoreIdx = lastIndexOf(fileName, "_");
    
    if (lastUnderscoreIdx < 0) {
        print("  ⚠ ERROR: No se puede extraer número de frame");
        skippedCount++;
        continue;
    }
    
    // Extract text after last underscore
    afterLastUnderscore = substring(fileName, lastUnderscoreIdx + 1);
    
    // Remove extension
    frameStr = replace(afterLastUnderscore, "\\..*", "");
    
    // Convert to number
    frameNum = parseInt(frameStr);
    
    print("    Frame: " + frameNum);
    
    // ----------------------------------------
    // Find corresponding BG file
    // ----------------------------------------
    bgFilePath = "";
    bgFileName = "";
    
    for (j = 0; j < bgFrameNumbers.length; j++) {
        if (bgFrameNumbers[j] == frameNum) {
            bgFilePath = bgMap[j];
            bgFileName = File.getName(bgFilePath);
            break;
        }
    }
    
    if (bgFilePath == "") {
        print("  ⚠ ERROR: No existe BG para frame " + frameNum);
        print("  ⚠ Saltando...");
        skippedCount++;
        continue;
    }
    
    print("    BG: " + bgFileName);
    
    // ----------------------------------------
    // Open cell image
    // ----------------------------------------
    open(filePath);
    cellTitle = getTitle();
    
    // Turn into 32-bit
    run("32-bit");
    
    // ----------------------------------------
    // Open corresponding BG frame
    // ----------------------------------------
    open(bgFilePath);
    bgTitle = getTitle();
    
    // Turn into 32-bit
    run("32-bit");
    
    // ----------------------------------------
    // Subtract BG from cell image
    // ----------------------------------------
    imageCalculator("Subtract create", cellTitle, bgTitle);
    
    // Result image name
    resultTitle = "Result of " + cellTitle;
    
    // ----------------------------------------
    // Save result
    // ----------------------------------------
    savePath = outputDir + fileName;
    saveAs("Tiff", savePath);
    
    print("    ✓ Guardado");
    
    // ----------------------------------------
    // Close windows
    // ----------------------------------------
    close(cellTitle);
    close(bgTitle);
    close(resultTitle);
    
    run("Collect Garbage");
    
    processedCount++;
}

print("");
print("====================================================");
print("   ✅ PROCESAMIENTO COMPLETADO");
print("====================================================");
print("   ✓ Imágenes procesadas: " + processedCount);
if (skippedCount > 0) {
    print("   ⚠ Archivos saltados: " + skippedCount);
}
print("   ✓ Resultados guardados en:");
print("     " + outputDir);
print("====================================================");
