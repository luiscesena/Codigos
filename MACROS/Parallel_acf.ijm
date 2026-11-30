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
                    if (matches(c, "[0-9]"))
                        numStr = numStr + c;
                    else
                        break;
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

    numStr = "";
    started = 0;

    for (p = lengthOf(base) - 1; p >= 0; p--) {
        ch = substring(base, p, p + 1);
        if (matches(ch, "[0-9]")) {
            numStr = ch + numStr;
            started = 1;
        } else {
            if (started == 1) break;
        }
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
if (lengthOf(parts) < 4)
    exit("Se esperaban 4 argumentos: inputDir|jStart|jEnd|keepProducts");

inputDir = parts[0];
if (!endsWith(inputDir, "/") && !endsWith(inputDir, "\\"))
    inputDir = inputDir + File.separator;

jStart = parseInt(parts[1]);
jEnd = parseInt(parts[2]);
keepProducts = parseInt(parts[3]);

if (isNaN(jStart) || isNaN(jEnd) || jStart < 1 || jEnd < jStart)
    exit("Rango de j inválido.");
if (isNaN(keepProducts)) keepProducts = 0;

// Ajusta según memoria/disco
chunkSize = 10;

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

if (validCount == 0)
    exit("No se detectaron archivos válidos en " + inputDir);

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
        if (fileCells[i] == cellNum)
            indices = Array.concat(indices, i);
    }

    if (lengthOf(indices) > 1)
        quicksort(indices, 0, lengthOf(indices) - 1);

    print("Procesando cell " + cellNum + " con " + lengthOf(indices) + " frames.");

    for (j = jStart; j <= jEnd; j++) {
        outDir = inputDir + "j" + j + File.separator;
        if (!File.exists(outDir)) File.makeDirectory(outDir);

        nPairs = lengthOf(indices) - j;
        if (nPairs <= 0) continue;

        blockMeans = newArray();
        blockCounts = newArray();
        blockIdx = 0;

        for (startF = 0; startF < nPairs; startF += chunkSize) {
            endF = startF + chunkSize - 1;
            if (endF >= nPairs) endF = nPairs - 1;

            openTitles = newArray();
            diskPaths = newArray();

            for (f = startF; f <= endF; f++) {
                idxA = indices[f];
                idxB = indices[f + j];

                pathA = inputDir + fileNames[idxA];
                pathB = inputDir + fileNames[idxB];

                if (!File.exists(pathA) || !File.exists(pathB)) continue;

                open(pathA);
                rename("A");

                open(pathB);
                rename("B");

                // === ACF: producto entre frame t y frame t+j ===
                imageCalculator("Multiply create 32-bit", "A", "B");

                titles = getList("image.titles");
                resultTitle = titles[lengthOf(titles) - 1];
                selectWindow(resultTitle);

                productTitle = "Product_c" + cellNum + "_j" + j + "_f" + f;
                rename(productTitle);

                closeIfOpen("A");
                closeIfOpen("B");

                outName = "cell" + cellNum + "_frame" + fileFrames[idxA] + "_vs_" + fileFrames[idxB] + ".tif";
                outPath = outDir + outName;

                if (keepProducts == 1) {
                    run("Duplicate...", "title=ProductSave");
                    selectWindow("ProductSave");
                    saveAs("Tiff", outPath);
                    close();
                    diskPaths = Array.concat(diskPaths, outPath);
                }

                openTitles = Array.concat(openTitles, productTitle);

                if (f % 25 == 0) run("Collect Garbage");
            }

            localCount = lengthOf(openTitles);
            print("Bloque cell " + cellNum + ", j=" + j + ", startF=" + startF + ", productos=" + localCount);

            if (localCount == 1) {
                selectWindow(openTitles[0]);

                blockMeanPath = outDir + "blockMean_cell" + cellNum + "_j" + j + "_b" + blockIdx + ".tif";
                run("Duplicate...", "title=BlockMeanSave");
                selectWindow("BlockMeanSave");
                saveAs("Tiff", blockMeanPath);
                close();

                closeIfOpen(openTitles[0]);

                blockMeans = Array.concat(blockMeans, blockMeanPath);
                blockCounts = Array.concat(blockCounts, 1);
                blockIdx++;

            } else if (localCount > 1) {
                run("Images to Stack", "name=BlockStack use");
                selectWindow("BlockStack");
                run("Z Project...", "projection=[Average Intensity]");

                projTitle = getTitle();
                blockMeanPath = outDir + "blockMean_cell" + cellNum + "_j" + j + "_b" + blockIdx + ".tif";

                run("Duplicate...", "title=BlockMeanSave");
                selectWindow("BlockMeanSave");
                saveAs("Tiff", blockMeanPath);
                close();

                closeIfOpen(projTitle);
                closeIfOpen("BlockStack");

                blockMeans = Array.concat(blockMeans, blockMeanPath);
                blockCounts = Array.concat(blockCounts, localCount);
                blockIdx++;
            }

            if (keepProducts == 0) {
                for (d = 0; d < lengthOf(diskPaths); d++) {
                    if (File.exists(diskPaths[d])) File.delete(diskPaths[d]);
                }
            }

            closeAllResidualWindows();
            run("Collect Garbage");
        }

        if (lengthOf(blockMeans) == 1) {
            if (File.exists(blockMeans[0])) {
                open(blockMeans[0]);
                avgOutPath = outDir + "cell" + cellNum + "_ACF_Average_j" + padZero(j) + ".tif";
                saveAs("Tiff", avgOutPath);
                close();
            }

        } else if (lengthOf(blockMeans) > 1) {
            totalCount = 0;
            for (b = 0; b < lengthOf(blockCounts); b++)
                totalCount = totalCount + blockCounts[b];

            weightedPaths = newArray();

            for (b = 0; b < lengthOf(blockMeans); b++) {
                if (!File.exists(blockMeans[b])) continue;

                open(blockMeans[b]);
                run("Multiply...", "value=" + blockCounts[b]);

                wName = outDir + "w_block_c" + cellNum + "_j" + j + "_b" + b + ".tif";
                run("Duplicate...", "title=WSave");
                selectWindow("WSave");
                saveAs("Tiff", wName);
                close();
                close();

                weightedPaths = Array.concat(weightedPaths, wName);
            }

            if (lengthOf(weightedPaths) == 1) {
                open(weightedPaths[0]);
                run("Divide...", "value=" + totalCount);

                avgOutPath = outDir + "cell" + cellNum + "_ACF_Average_j" + padZero(j) + ".tif";
                run("Duplicate...", "title=AvgSave");
                selectWindow("AvgSave");
                saveAs("Tiff", avgOutPath);
                close();
                close();

            } else if (lengthOf(weightedPaths) > 1) {
                for (b = 0; b < lengthOf(weightedPaths); b++) {
                    if (File.exists(weightedPaths[b])) open(weightedPaths[b]);
                }

                run("Images to Stack", "name=WStack use");
                selectWindow("WStack");
                run("Z Project...", "projection=[Sum Slices]");
                run("Divide...", "value=" + totalCount);

                avgOutPath = outDir + "cell" + cellNum + "_ACF_Average_j" + padZero(j) + ".tif";
                run("Duplicate...", "title=AvgSave");
                selectWindow("AvgSave");
                saveAs("Tiff", avgOutPath);
                close();

                projTitle2 = getTitle();
                closeIfOpen(projTitle2);
                closeIfOpen("WStack");
            }

            if (keepProducts == 0) {
                for (b = 0; b < lengthOf(blockMeans); b++) {
                    if (File.exists(blockMeans[b])) File.delete(blockMeans[b]);
                }
                for (b = 0; b < lengthOf(weightedPaths); b++) {
                    if (File.exists(weightedPaths[b])) File.delete(weightedPaths[b]);
                }
            }
        }

        print("j=" + j + " completado.");
        closeAllResidualWindows();
        run("Collect Garbage");
    }
}

setBatchMode(false);
run("Collect Garbage");
print("=== Parallel_acf completado correctamente ===");