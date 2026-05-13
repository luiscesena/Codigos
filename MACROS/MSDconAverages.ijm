run("Close All");
run("Collect Garbage");



//Para asegurar orden alfabetico=orden numerico
function padZero(n) {
    if (n < 10)
        return "000" + n;
    else if (n < 100)
        return "00" + n;
    else if (n < 1000)
        return "0" + n;
    else
        return "" + n;
}




// === 1. Configuración de Carpetas ===
inputDir = getDirectory("Selecciona la carpeta con las imágenes");
if (inputDir == "") exit();

n = getNumber("Salto máximo (n):", 1);
averagesDir = inputDir + "Averages" + File.separator;
if (!File.exists(averagesDir)) File.makeDirectory(averagesDir);

// === 2. Lectura Inteligente de Archivos ===
list = getFileList(inputDir);
fileNames = newArray(list.length); 
fileCells = newArray(list.length); 
fileFrames = newArray(list.length);
validCount = 0;

for (i = 0; i < list.length; i++) {
    name = list[i];
    if (!(endsWith(name, ".tif") || endsWith(name, ".tiff"))) continue;

    tokens = split(name, "_.");
    cell = -1;
    frame = -1;

    for (t = 0; t < tokens.length; t++) {
        tokenLower = toLowerCase(tokens[t]);
        // Ignora "cells" y busca el que contiene "cell" + número (ej. cell12)
        if (indexOf(tokenLower, "cell") != -1 && tokenLower != "cells") {
            numPart = replace(tokenLower, "cell", "");
            cell = parseInt(numPart);
        }
    }

    // El frame es el último bloque numérico antes de la extensión
    for (t = tokens.length - 1; t >= 0; t--) {
        val = parseInt(tokens[t]);
        if (!isNaN(val) && frame == -1) {
            frame = val;
            break;
        }
    }

    if (cell != -1 && !isNaN(frame)) {
        fileNames[validCount] = name;
        fileCells[validCount] = cell;
        fileFrames[validCount] = frame;
        validCount++;
    }
}

if (validCount == 0) exit("No se detectaron archivos válidos. Revisa el formato.");

// === [Funciones de Ordenación QuickSort] ===
function swap(arr, a, b) { tmp = arr[a]; arr[a] = arr[b]; arr[b] = tmp; }
function partition(arr, left, right) {
    pivot = fileFrames[arr[floor((left+right)/2)]];
    i = left; j = right;
    while (i <= j) {
        while (fileFrames[arr[i]] < pivot) i++;
        while (fileFrames[arr[j]] > pivot) j--;
        if (i <= j) { swap(arr, i, j); i++; j--; }
    }
    return i;
}
function quicksort(arr, left, right) {
    if (left >= right) return;
    index = partition(arr, left, right);
    if (left < index-1) quicksort(arr, left, index-1);
    if (index < right) quicksort(arr, index, right);
}

// === 3. Procesamiento Masivo ===
uniqueCells = newArray();
for (i = 0; i < validCount; i++) {
    key = "" + fileCells[i];
    found = 0;
    for (m = 0; m < lengthOf(uniqueCells); m++) {
        if (uniqueCells[m] == key) { found = 1; break; }
    }
    if (found == 0) uniqueCells = Array.concat(uniqueCells, key);
}

for (u = 0; u < lengthOf(uniqueCells); u++) {
    cellNum = parseInt(uniqueCells[u]);
    indices = newArray();
    for (i = 0; i < validCount; i++) {
        if (fileCells[i] == cellNum) indices = Array.concat(indices, i);
    }
    
    if (lengthOf(indices) > 1) quicksort(indices, 0, lengthOf(indices)-1);

    for (j = 1; j <= n; j++) {
        outDir = inputDir + "j" + j + File.separator;
        if (!File.exists(outDir)) File.makeDirectory(outDir);
        
        print("Procesando Célula " + cellNum + " con salto j=" + j);

        for (f = 0; f < lengthOf(indices)-j; f++) {
            open(inputDir + fileNames[indices[f]]); rename("A");
            open(inputDir + fileNames[indices[f+j]]); rename("B");
            
            imageCalculator("Subtract create 32-bit", "A", "B");
            run("Square");
            
            outName = "cell" + cellNum + "_frame" + fileFrames[indices[f]] + "_vs_" + fileFrames[indices[f+j]] + ".tif";
            saveAs("Tiff", outDir + outName);
            
            close(); close("A"); close("B");

            // Limpieza de memoria cada 100 fotos para evitar bloqueos
            if (f % 100 == 0) run("Collect Garbage");
        }

        // Generar Promedio de la célula para este j
        run("Image Sequence...", "open=[" + outDir + "] file=cell" + cellNum + " sort");
        run("Z Project...", "projection=[Average Intensity]");
        avgOutName = "cell" + cellNum + "_DiffSquared_Average_j" + padZero(j) + ".tif";
        saveAs("Tiff", averagesDir + avgOutName);
        close(); close(); 
    }
}
print("=== PROCESO FINALIZADO CON ÉXITO ===");