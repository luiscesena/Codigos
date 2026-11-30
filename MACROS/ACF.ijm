// === Seleccionar carpeta con imágenes ===
inputDir = getDirectory("Selecciona la carpeta con las imágenes (.tif)");
if (inputDir == "") exit("No se seleccionó carpeta.");

// Carpeta única para todos los promedios
averagesDir = inputDir + "Averages" + File.separator;
File.makeDirectory(averagesDir);

// Solicitar salto máximo
n = getNumber("Introduce el valor máximo de salto (n):",0);

// Obtener lista de archivos y contar solo .tif/.tiff
list = getFileList(inputDir);
fileCount = 0;
for (i = 0; i < lengthOf(list); i++) {
    name = list[i];
    if (endsWith(name, ".tif") || endsWith(name, ".tiff"))
        fileCount++;
}

// Arrays de tamaño máximo (fileCount)
fileNames  = newArray(fileCount);
fileCells  = newArray(fileCount);
fileFrames = newArray(fileCount);
fileTypes  = newArray(fileCount);

validCount = 0;
for (i = 0; i < lengthOf(list); i++) {
    name = list[i];
    if (!(endsWith(name, ".tif") || endsWith(name, ".tiff"))) continue;

    // === Extraer célula, frame y tipo ===
    tokens = split(name, "_");
    cell = -1;
    frame = -1;
    type = "";
    for (t = 0; t < lengthOf(tokens); t++) {
        if (startsWith(tokens[t], "cell")) {
            cell = parseInt(replace(tokens[t], "cell", ""));
            if (t+1 < lengthOf(tokens)) {
                frame = parseInt(replace(replace(tokens[t+1], ".tif", ""), ".tiff", ""));
            }
            if (t+2 < lengthOf(tokens)) {
                type = replace(replace(tokens[t+2], ".tif", ""), ".tiff", "");
            }
        }
    }

    if (cell == -1 || frame == -1 || type == "") {
        print("Ignorado (no coincide patrón cell): " + name);
        continue;
    }

    fileNames[validCount]  = name;
    fileCells[validCount]  = cell;
    fileFrames[validCount] = frame;
    fileTypes[validCount]  = type;
    validCount++;
}

// === Crear lista única de células con tipo ===
uniqueCells = newArray();
for (i = 0; i < validCount; i++) {
    if (isNaN(fileCells[i]) || fileTypes[i] == "") continue;
    key = "" + fileCells[i] + "_" + fileTypes[i]; // forzar string
    found = 0;
    for (j = 0; j < lengthOf(uniqueCells); j++) {
        if (uniqueCells[j] == key) {
            found = 1;
            break;
        }
    }
    if (found == 0) uniqueCells = Array.concat(uniqueCells, key);
}

// === Procesar cada célula ===
for (u = 0; u < lengthOf(uniqueCells); u++) {
    key = uniqueCells[u];
    if (key == "" || key == "NaN") continue;
    splitKey = split(key, "_");
    if (lengthOf(splitKey) < 2) continue;

    cellNum = parseInt(splitKey[0]);
    cellType = splitKey[1];

    // Filtrar índices de esta célula
    indices = newArray();
    for (i = 0; i < validCount; i++) {
        if (fileCells[i] == cellNum && fileTypes[i] == cellType) {
            indices = Array.concat(indices, i);
        }
    }

    // Ordenar índices por frame
    for (a = 0; a < lengthOf(indices)-1; a++) {
        for (b = a+1; b < lengthOf(indices); b++) {
            if (fileFrames[indices[b]] < fileFrames[indices[a]]) {
                tmp = indices[a]; indices[a] = indices[b]; indices[b] = tmp;
            }
        }
    }

    print("=== Procesando célula " + key + " con " + lengthOf(indices) + " frames ===");

    // === Calcular productos y promedio por salto j ===
    for (j = 1; j <= n; j++) {
        outDir = inputDir + "j" + j + File.separator;
        File.makeDirectory(outDir);

        // Lista para acumular multiplicaciones
        multList = newArray();

        for (f = 0; f < lengthOf(indices)-j; f++) {
            idxA = indices[f];
            idxB = indices[f+j];

            open(inputDir + fileNames[idxA]); rename("A");
            open(inputDir + fileNames[idxB]); rename("B");

            imageCalculator("Multiply create 32-bit","A","B");
            rename("Mult");

            outName = key + "_frame" + fileFrames[idxA] + "_vs_" + fileFrames[idxB] + ".tif";
            saveAs("Tiff", outDir + outName);

            // Guardar en lista para promedio
            multList = Array.concat(multList, outDir + outName);

            close("A"); close("B"); close("Mult"); close(outName);
        }

        // === Promedio de todos los productos usando Z Projection ===
        if (lengthOf(multList) > 0) {
            // Abrir todos los productos y renombrar
            for (d = 0; d < lengthOf(multList); d++) {
                open(multList[d]);
                rename("Mult" + d);
            }

            // Crear stack
            imageTitles = getList("image.titles");
            selectWindow(imageTitles[0]);
            for (d = 1; d < lengthOf(imageTitles); d++) {
                selectWindow(imageTitles[d]);
                run("Images to Stack", "name=TempStack title=[] keep");
            }

            // Z Project
            selectWindow("TempStack");
            run("Z Project...", "projection=[Average Intensity]");

            avgOutName = averagesDir + key + "_Mult_Average_j" + j + ".tif";
            saveAs("Tiff", avgOutName);
            close(); // cerrar promedio

            // Cerrar cualquier ventana restante
            imageTitles = getList("image.titles");
            for (d = 0; d < lengthOf(imageTitles); d++) {
                selectWindow(imageTitles[d]);
                close();
            }
        }

    }
}

print("=== Macro completado correctamente ===");
print("Todos los promedios se han guardado en: " + averagesDir);