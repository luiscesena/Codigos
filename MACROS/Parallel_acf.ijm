function swap(arr, a, b) { tmp = arr[a]; arr[a] = arr[b]; arr[b] = tmp; }

function partition(arr, left, right) {
    pivot = fileFrames[arr[floor((left + right) / 2)]];
    i = left; k = right;
    while (i <= k) {
        while (fileFrames[arr[i]] < pivot) i++;
        while (fileFrames[arr[k]] > pivot) k--;
        if (i <= k) { swap(arr, i, k); i++; k--; }
    }
    return i;
}

function quicksort(arr, left, right) {
    if (left >= right) return;
    index = partition(arr, left, right);
    if (left < index - 1) quicksort(arr, left, index - 1);
    if (index < right) quicksort(arr, index, right);
}

function padZero(n) {
    if (n < 10) return "000" + n;
    else if (n < 100) return "00" + n;
    else if (n < 1000) return "0" + n;
    else return "" + n;
}

function extractCellNumber(name) {
    lower = toLowerCase(name);
    searchFrom = 0;
    while (searchFrom < lengthOf(lower)) {
        idx = indexOf(lower, "cell", searchFrom);
        if (idx == -1) break;
        nextPos = idx + 4;
        if (nextPos < lengthOf(lower)) {
            ch = substring(lower, nextPos, nextPos + 1);
            if (matches(ch, "[0-9]")) {
                numStr = "";
                for (p = nextPos; p < lengthOf(lower); p++) {
                    c = substring(lower, p, p + 1);
                    if (matches(c, "[0-9]")) numStr = numStr + c;
                    else break;
                }
                if (numStr != "") return parseInt(numStr);
            }
        }
        searchFrom = idx + 1;
    }
    return -1;
}

function extractLastNumberBeforeExtension(name) {
    base = replace(name, ".tiff", "");
    base = replace(base, ".tif", "");
    numStr = ""; started = 0;
    for (p = lengthOf(base) - 1; p >= 0; p--) {
        ch = substring(base, p, p + 1);
        if (matches(ch, "[0-9]")) { numStr = ch + numStr; started = 1; }
        else { if (started == 1) break; }
    }
    if (numStr == "") return -1;
    return parseInt(numStr);
}

run("Close All");
run("Collect Garbage");
setBatchMode(true);

arg = getArgument();
if (arg == "") exit("No se recibieron argumentos.");
parts = split(arg, "|");
if (lengthOf(parts) < 3)
    exit("Se esperaban 3 argumentos: inputDir|jStart|jEnd");

inputDir = parts[0];
if (!endsWith(inputDir, "/") && !endsWith(inputDir, "\\"))
    inputDir = inputDir + File.separator;

jStart = parseInt(parts[1]);
jEnd = parseInt(parts[2]);
if (isNaN(jStart) || isNaN(jEnd) || jStart < 0 || jEnd < jStart)
    exit("Rango de j inválido.");

list = getFileList(inputDir);
fileNames = newArray(lengthOf(list));
fileCells = newArray(lengthOf(list));
fileFrames = newArray(lengthOf(list));
validCount = 0;

for (i = 0; i < lengthOf(list); i++) {
    name = list[i];
    if (!(endsWith(name, ".tif") || endsWith(name, ".tiff"))) continue;
    cell = extractCellNumber(name);
    frame = extractLastNumberBeforeExtension(name);
    if (cell == -1 || frame == -1 || isNaN(cell) || isNaN(frame)) {
        print("Ignorado: " + name);
        continue;
    }
    fileNames[validCount] = name;
    fileCells[validCount] = cell;
    fileFrames[validCount] = frame;
    validCount++;
}
print("Archivos válidos detectados: " + validCount);
if (validCount == 0) exit("No se detectaron archivos válidos en " + inputDir);

uniqueCells = newArray();
for (i = 0; i < validCount; i++) {
    key = "" + fileCells[i];
    found = 0;
    for (m = 0; m < lengthOf(uniqueCells); m++)
        if (uniqueCells[m] == key) { found = 1; break; }
    if (found == 0) uniqueCells = Array.concat(uniqueCells, key);
}

for (u = 0; u < lengthOf(uniqueCells); u++) {
    cellNum = parseInt(uniqueCells[u]);
    indices = newArray();
    for (i = 0; i < validCount; i++)
        if (fileCells[i] == cellNum) indices = Array.concat(indices, i);
    if (lengthOf(indices) > 1) quicksort(indices, 0, lengthOf(indices) - 1);
    print("Procesando cell " + cellNum + " con " + lengthOf(indices) + " frames.");

    for (j = jStart; j <= jEnd; j++) {
        nPairs = lengthOf(indices) - j;
        if (nPairs <= 0) continue;

        outDir = inputDir + "j" + j + File.separator;
        if (!File.exists(outDir)) File.makeDirectory(outDir);

        sumID = 0;
        for (f = 0; f < nPairs; f++) {
            open(inputDir + fileNames[indices[f]]);
            idA = getImageID();
            open(inputDir + fileNames[indices[f + j]]);
            idB = getImageID();

            imageCalculator("Multiply create 32-bit", idA, idB);
            idP = getImageID();

            selectImage(idA); close();
            selectImage(idB); close();

            if (sumID == 0) {
                sumID = idP;
            } else {
                imageCalculator("Add", sumID, idP);
                selectImage(idP); close();
            }
            if (f % 50 == 0) run("Collect Garbage");
        }

        selectImage(sumID);
        run("Divide...", "value=" + nPairs);
        saveAs("Tiff", outDir + "cell" + cellNum + "_Mult_Average_j" + padZero(j) + ".tif");

        print("cell " + cellNum + " j=" + j + " completado (" + nPairs + " pares).");
        run("Close All");
        run("Collect Garbage");
    }
}

setBatchMode(false);
print("=== Parallel_acf completado correctamente ===");