// Macro ImageJ/Fiji - Lógica Original con Nombres de Archivo Originales
run("Close All");
run("Collect Garbage");

// === 1. Configuración ===
inputDir = getDirectory("Selecciona la carpeta con las imágenes (.tif)");
if (inputDir == "") exit("No se seleccionó carpeta.");

n = getNumber("Introduce el valor máximo de salto (n):", 1);
if (isNaN(n) || n < 0) exit("Valor de n inválido.");

// Carpeta de organización central (Nombre cambiado a "Averages")
averagesDir = inputDir + "Averages" + File.separator;
if (!File.exists(averagesDir)) File.makeDirectory(averagesDir);

// === 2. Obtener lista y extraer cellN y frame (Lógica Iterativa) ===
list = getFileList(inputDir);
fileNames  = newArray(list.length);
fileCells  = newArray(list.length);
fileFrames = newArray(list.length);
validCount = 0;

for (i = 0; i < list.length; i++) {
    name = list[i];
    if (!(endsWith(name, ".tif") || endsWith(name, ".tiff"))) continue;

    tokens = split(name, "_");
    cell = -1;
    frame = -1;

    for (t = 0; t < lengthOf(tokens); t++) {
        if (startsWith(tokens[t], "cell")) {
            cell = parseInt(replace(tokens[t], "cell", ""));
            if (t+1 < lengthOf(tokens)) {
                tmpFrame = replace(replace(tokens[t+1], ".tif", ""), ".tiff", "");
                frame = parseInt(tmpFrame);
            }
            break; 
        }
    }

    if (cell != -1 && frame != -1) {
        fileNames[validCount]  = name;
        fileCells[validCount]  = cell;
        fileFrames[validCount] = frame;
        validCount++;
    }
}

if (validCount == 0) exit("No se encontraron archivos con el formato esperado.");

// === 3. Identificación de Células y Quicksort ===
uniqueCells = newArray();
for (i = 0; i < validCount; i++) {
    key = "" + fileCells[i];
    found = 0;
    for (j = 0; j < lengthOf(uniqueCells); j++) {
        if (uniqueCells[j] == key) { found = 1; break; }
    }
    if (found == 0) uniqueCells = Array.concat(uniqueCells, key);
}

function swap(arr, a, b) { tmp = arr[a]; arr[a] = arr[b]; arr[b] = tmp; }
function partition(arr, left, right) {
    pivot = fileFrames[arr[Math.floor((left+right)/2)]];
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

// === 4. Procesamiento ===
for (u = 0; u < lengthOf(uniqueCells); u++) {
    cellNum = parseInt(uniqueCells[u]);
    indices = newArray();
    for (i = 0; i < validCount; i++) {
        if (fileCells[i] == cellNum) indices = Array.concat(indices, i);
    }
    
    if (lengthOf(indices) > 1) quicksort(indices, 0, lengthOf(indices)-1);

    print("=== Procesando célula " + cellNum + " ===");

    for (j = 1; j <= n; j++) {
        outDir = inputDir + "j" + j + File.separator;
        if (!File.exists(outDir)) File.makeDirectory(outDir);
        diffList = newArray();

        for (f = 0; f < lengthOf(indices)-j; f++) {
            idxA = indices[f];
            idxB = indices[f+j];

            open(inputDir + fileNames[idxA]); rename("winA");
            open(inputDir + fileNames[idxB]); rename("winB");

            imageCalculator("Subtract create 32-bit", "winA", "winB");
            rename("diffWin");
            run("Square");

            outName = "cell" + cellNum + "_frame" + fileFrames[idxA] + "_vs_" + fileFrames[idxB] + ".tif";
            saveAs("Tiff", outDir + outName);
            diffList = Array.concat(diffList, outDir + outName);

            close(); close("winA"); close("winB");
        }

        // --- Generar Promedio DIRECTAMENTE en la carpeta Averages ---
        if (lengthOf(diffList) > 0) {
            run("Image Sequence...", "open=[" + outDir + "] file=cell" + cellNum + " sort");
            run("Z Project...", "projection=[Average Intensity]");
            
            // Nombre de archivo promedio original
            avgOutName = "cell" + cellNum + "_DiffSquared_Average_j" + j + ".tif";
            
            // Guardar directamente en Averages
            saveAs("Tiff", averagesDir + avgOutName);
            
            close(); // cierra proyección
            close(); // cierra stack (secuencia)
            run("Collect Garbage");
        }
    }
}

print("=== Macro completado. Resultados promediados en la carpeta /Averages ===");