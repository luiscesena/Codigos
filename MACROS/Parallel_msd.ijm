function padZero(n) {
    if (n < 10) return "000" + n;
    else if (n < 100) return "00" + n;
    else if (n < 1000) return "0" + n;
    else return "" + n;
}

function swap(arr, a, b) {
    tmp = arr[a];
    arr[a] = arr[b];
    arr[b] = tmp;
}

function partition(arr, left, right) {
    pivot = fileFrames[arr[floor((left + right) / 2)]];
    i = left;
    j = right;
    while (i <= j) {
        while (fileFrames[arr[i]] < pivot) i++;
        while (fileFrames[arr[j]] > pivot) j--;
        if (i <= j) {
            swap(arr, i, j);
            i++;
            j--;
        }
    }
    return i;
}

function quicksort(arr, left, right) {
    if (left >= right) return;
    index = partition(arr, left, right);
    if (left < index - 1) quicksort(arr, left, index - 1);
    if (index < right) quicksort(arr, index, right);
}

function closeIfOpen(title) {
    if (isOpen(title)) {
        selectWindow(title);
        close();
    }
}

function closeAllResidualWindows() {
    titles = getList("image.titles");
    for (k = 0; k < lengthOf(titles); k++) {
        if (isOpen(titles[k])) {
            selectWindow(titles[k]);
            close();
        }
    }
}

run("Close All");
run("Collect Garbage");
setBatchMode(true);

arg = getArgument();
if (arg == "") exit("No se recibieron argumentos.");

// Formato: inputDir|jStart|jEnd|keepDiffs
parts = split(arg, "|");
if (lengthOf(parts) < 4) exit("Se esperaban 4 argumentos: inputDir|jStart|jEnd|keepDiffs");

inputDir = parts[0];
if (!endsWith(inputDir, "/") && !endsWith(inputDir, "\\")) inputDir = inputDir + File.separator;

jStart = parseInt(parts[1]);
jEnd = parseInt(parts[2]);
keepDiffs = parseInt(parts[3]);

if (isNaN(jStart) || isNaN(jEnd) || jStart < 1 || jEnd < jStart)
    exit("Rango de j inválido.");
if (isNaN(keepDiffs)) keepDiffs = 0;

list = getFileList(inputDir);
fileNames = newArray(lengthOf(list));
fileCells = newArray(lengthOf(list));
fileFrames = newArray(lengthOf(list));
validCount = 0;

for (i = 0; i < lengthOf(list); i++) {
    name = list[i];
    if (!(endsWith(name, ".tif") || endsWith(name, ".tiff"))) continue;

    tokens = split(name, "_.");
    cell = -1;
    frame = -1;

    for (t = 0; t < lengthOf(tokens); t++) {
        tokenLower = toLowerCase(tokens[t]);
        if (indexOf(tokenLower, "cell") != -1 && tokenLower != "cells") {
            numPart = replace(tokenLower, "cell", "");
            candidateCell = parseInt(numPart);
            if (!isNaN(candidateCell)) cell = candidateCell;
        }
    }

    for (t = lengthOf(tokens) - 1; t >= 0; t--) {
        val = parseInt(tokens[t]);
        if (!isNaN(val)) {
            frame = val;
            break;
        }
    }

    if (cell == -1 || isNaN(frame)) continue;

    fileNames[validCount] = name;
    fileCells[validCount] = cell;
    fileFrames[validCount] = frame;
    validCount++;
}

if (validCount == 0) exit("No se detectaron archivos válidos en " + inputDir);

uniqueCells = newArray();
for (i = 0; i < validCount; i++) {
    key = "" + fileCells[i];
    found = 0;
    for (j = 0; j < lengthOf(uniqueCells); j++) {
        if (uniqueCells[j] == key) {
            found = 1;
            break;
        }
    }
    if (found == 0) uniqueCells = Array.concat(uniqueCells, key);
}

for (u = 0; u < lengthOf(uniqueCells); u++) {
    cellNum = parseInt(uniqueCells[u]);
    indices = newArray();

    for (i = 0; i < validCount; i++) {
        if (fileCells[i] == cellNum) indices = Array.concat(indices, i);
    }

    if (lengthOf(indices) > 1) quicksort(indices, 0, lengthOf(indices) - 1);

    for (j = jStart; j <= jEnd; j++) {
        outDir = inputDir + "j" + j + File.separator;
        if (!File.exists(outDir)) File.makeDirectory(outDir);

        diffList = newArray();

        for (f = 0; f < lengthOf(indices) - j; f++) {
            idxA = indices[f];
            idxB = indices[f + j];

            pathA = inputDir + fileNames[idxA];
            pathB = inputDir + fileNames[idxB];

            if (!File.exists(pathA) || !File.exists(pathB)) continue;

            open(pathA); rename("A");
            open(pathB); rename("B");

            imageCalculator("Subtract create 32-bit", "A", "B");
            run("Square");

            outName = "cell" + cellNum + "_frame" + fileFrames[idxA] + "_vs_" + fileFrames[idxB] + ".tif";
            outPath = outDir + outName;
            saveAs("Tiff", outPath);
            diffList = Array.concat(diffList, outPath);

            close();
            closeIfOpen("A");
            closeIfOpen("B");

            if (f % 50 == 0) run("Collect Garbage");
        }

        if (lengthOf(diffList) > 0) {
            // Abrir los diffs y crear stack
            for (d = 0; d < lengthOf(diffList); d++) {
                if (!File.exists(diffList[d])) continue;
                open(diffList[d]);
            }

            run("Images to Stack", "name=Stack use");

            run("Z Project...", "projection=[Average Intensity]");
            avgOutPath = outDir + "cell" + cellNum + "_DiffSquared_Average_j" + padZero(j) + ".tif";
            saveAs("Tiff", avgOutPath);

            close();
            if (isOpen("Stack")) {
                selectWindow("Stack");
                close();
            }

            closeAllResidualWindows();
            run("Collect Garbage");

            if (keepDiffs == 0) {
                for (d = 0; d < lengthOf(diffList); d++) {
                    p = diffList[d];
                    if (File.exists(p)) File.delete(p);
                }
            }
        }
    }
}

setBatchMode(false);
run("Collect Garbage");
print("=== Parallel_msd completado correctamente ===");