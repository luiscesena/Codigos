run("Close All");
run("Collect Garbage");
setBatchMode(true);

// ============================
// Argumentos: cellDir,jStart,jEnd,keepDiffs
// ============================
args = getArgument();
argParts = split(args, ",");

if (lengthOf(argParts) < 4)
    exit("Se esperan 4 argumentos: cellDir,jStart,jEnd,keepDiffs");

cellDir   = argParts[0];
jStart    = parseInt(argParts[1]);
jEnd      = parseInt(argParts[2]);
keepDiffs = parseInt(argParts[3]);

if (cellDir == "")
    exit("No se recibió carpeta de célula.");

if (isNaN(jStart) || isNaN(jEnd))
    exit("jStart o jEnd no son válidos.");

if (isNaN(keepDiffs))
    keepDiffs = 1;

cellDir = replace(cellDir, "\\\\", "/");
if (!endsWith(cellDir, "/"))
    cellDir = cellDir + "/";

// ============================
// Nombre de la célula
// ============================
tmpPath = cellDir;
if (endsWith(tmpPath, "/"))
    tmpPath = substring(tmpPath, 0, lengthOf(tmpPath)-1);

pathParts = split(tmpPath, "/");
cellName = pathParts[lengthOf(pathParts)-1];

// ============================
// padZero
// ============================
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

// ============================
// Leer TIFFs
// ============================
list = getFileList(cellDir);
fileNames  = newArray(list.length);
fileFrames = newArray(list.length);
validCount = 0;

for (i = 0; i < list.length; i++) {
    name = list[i];

    if (!(endsWith(name, ".tif") || endsWith(name, ".tiff")))
        continue;

    tokens = split(name, "_.");
    frame = -1;

    for (t = tokens.length - 1; t >= 0; t--) {
        val = parseInt(tokens[t]);
        if (!isNaN(val)) {
            frame = val;
            break;
        }
    }

    if (!isNaN(frame) && frame != -1) {
        fileNames[validCount]  = name;
        fileFrames[validCount] = frame;
        validCount++;
    }
}

if (validCount == 0)
    exit("No se detectaron archivos TIFF válidos en " + cellDir);

// ============================
// Ordenar por frame real
// ============================
function swap(arr, a, b) {
    tmp = arr[a];
    arr[a] = arr[b];
    arr[b] = tmp;
}

function partition(arr, left, right) {
    pivot = fileFrames[arr[floor((left + right) / 2)]];
    i = left;
    j2 = right;

    while (i <= j2) {
        while (fileFrames[arr[i]] < pivot) i++;
        while (fileFrames[arr[j2]] > pivot) j2--;
        if (i <= j2) {
            swap(arr, i, j2);
            i++;
            j2--;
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

indices = newArray(validCount);
for (i = 0; i < validCount; i++)
    indices[i] = i;

if (validCount > 1)
    quicksort(indices, 0, validCount - 1);

// ============================
// Carpeta Averages
// ============================
averagesDir = cellDir + "Averages/";
if (!File.exists(averagesDir))
    File.makeDirectory(averagesDir);

print("Cell=" + cellName + " | jStart=" + jStart + " | jEnd=" + jEnd + " | keepDiffs=" + keepDiffs + " | frames=" + validCount);

// ============================
// Procesar rango de j
// ============================
for (j = jStart; j <= jEnd; j++) {

    if (j > floor(validCount / 2)) {
        print("Saltando j=" + j + " porque supera floor(nFrames/2)");
        continue;
    }

    nPairs = validCount - j;
    if (nPairs <= 0) {
        print("Saltando j=" + j + " porque nPairs<=0");
        continue;
    }

    print("Procesando " + cellName + " con j=" + j + " | pares=" + nPairs);

    // ============================
    // Primer par -> inicializa acumulador
    // ============================
    open(cellDir + fileNames[indices[0]]);
    rename("A");

    open(cellDir + fileNames[indices[j]]);
    rename("B");

    imageCalculator("Subtract create 32-bit", "A", "B");
    rename("DIFF");
    run("Square");

    selectWindow("DIFF");
    rename("AVG_ACC");

    close("A");
    close("B");

    // ============================
    // Acumular el resto de pares
    // ============================
    for (f = 1; f < nPairs; f++) {
        open(cellDir + fileNames[indices[f]]);
        rename("A");

        open(cellDir + fileNames[indices[f + j]]);
        rename("B");

        imageCalculator("Subtract create 32-bit", "A", "B");
        rename("DIFF");
        run("Square");

        imageCalculator("Add create 32-bit", "AVG_ACC", "DIFF");
        rename("NEW_ACC");

        close("AVG_ACC");
        close("DIFF");
        close("A");
        close("B");

        selectWindow("NEW_ACC");
        rename("AVG_ACC");

        if (f % 100 == 0)
            run("Collect Garbage");
    }

    // ============================
    // Dividir por el número de pares
    // ============================
    selectWindow("AVG_ACC");
    run("Divide...", "value=" + nPairs);

    // ============================
    // Guardar promedio final
    // ============================
    avgOutName = cellName + "_DiffSquared_Average_j" + padZero(j) + ".tif";
    savePath = averagesDir + avgOutName;
    saveAs("Tiff", savePath);
    print("Guardado: " + savePath);

    close("AVG_ACC");
    run("Collect Garbage");
}

run("Close All");
setBatchMode(false);
print("=== FINALIZADO " + cellName + " | j=" + jStart + ":" + jEnd + " | keepDiffs=" + keepDiffs + " ===");