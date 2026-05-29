run("Close All");
run("Collect Garbage");
setBatchMode(true);

// ============================
// Argumentos: cellDir,jStart,jEnd
// ============================
args = getArgument();
argParts = split(args, ",");

if (lengthOf(argParts) < 3)
    exit("Se esperan 3 argumentos: cellDir,jStart,jEnd");

cellDir = argParts[0];
jStart  = parseInt(argParts[1]);
jEnd    = parseInt(argParts[2]);

if (cellDir == "")
    exit("No se recibió carpeta de célula.");

cellDir = replace(cellDir, "\\", "/");
if (!endsWith(cellDir, "/"))
    cellDir = cellDir + "/";

// Nombre de la célula
tmpPath = cellDir;
if (endsWith(tmpPath, "/"))
    tmpPath = substring(tmpPath, 0, lengthOf(tmpPath)-1);

pathParts = split(tmpPath, "/");
cellName = pathParts[lengthOf(pathParts)-1];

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
// Carpetas de salida
// ============================
averagesDir = cellDir + "Averages/";
if (!File.exists(averagesDir))
    File.makeDirectory(averagesDir);

print("Cell=" + cellName + " | jStart=" + jStart + " | jEnd=" + jEnd + " | frames=" + validCount);

// ============================
// Procesar rango de j
// ============================
for (j = jStart; j <= jEnd; j++) {

    if (j > floor(validCount / 2)) {
        print("Saltando j=" + j + " porque supera floor(nFrames/2)");
        continue;
    }

    outDir = cellDir + "j" + j + "/";
    if (!File.exists(outDir))
        File.makeDirectory(outDir);

    print("Procesando " + cellName + " con j=" + j);

    for (f = 0; f < validCount - j; f++) {
        open(cellDir + fileNames[indices[f]]);
        rename("A");

        open(cellDir + fileNames[indices[f + j]]);
        rename("B");

        imageCalculator("Subtract create 32-bit", "A", "B");
        run("Square");

        outName = cellName + "_frame" + fileFrames[indices[f]] + "_vs_" + fileFrames[indices[f + j]] + ".tif";
        saveAs("Tiff", outDir + outName);

        close();
        close("A");
        close("B");

        if (f % 100 == 0)
            run("Collect Garbage");
    }

    // Leer resultados generados para este j
    seqList = getFileList(outDir);
    tifCount = 0;

    for (q = 0; q < seqList.length; q++) {
        if (endsWith(seqList[q], ".tif") || endsWith(seqList[q], ".tiff"))
            tifCount++;
    }

    if (tifCount == 0) {
        print("No se generaron imágenes para j=" + j);
        continue;
    }

    // Abrir todas
    for (q = 0; q < seqList.length; q++) {
        if (endsWith(seqList[q], ".tif") || endsWith(seqList[q], ".tiff"))
            open(outDir + seqList[q]);
    }

    if (nImages == 0) {
        print("No se pudieron abrir imágenes para j=" + j);
        continue;
    }

    run("Images to Stack", "name=stack title=[] use");
    run("Z Project...", "projection=[Average Intensity]");

    avgOutName = cellName + "_DiffSquared_Average_j" + padZero(j) + ".tif";
    savePath = averagesDir + avgOutName;
    saveAs("Tiff", savePath);

    run("Close All");
    setBatchMode(true);
}

run("Close All");
setBatchMode(false);
print("=== FINALIZADO " + cellName + " | j=" + jStart + ":" + jEnd + " ===");