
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



// Macro ImageJ/Fiji - Optimizado: ordenamiento, manejo de memoria, errores y limpieza
run("Close All");
run("Collect Garbage"); // libera memoria de imágenes previas

// === Configuración ===
inputDir = getDirectory("Selecciona la carpeta con las imágenes (.tif)");
if (inputDir == "") exit("No se seleccionó carpeta.");

n = getNumber("Introduce el valor máximo de salto (n):",0);
if (isNaN(n) || n < 0) exit("Valor de n inválido.");

// Si quieres conservar los diffs intermedios pon 1, si no 0
keepDiffs = 1;

// === Obtener lista de archivos y contar solo .tif/.tiff ===
list = getFileList(inputDir);
fileCount = 0;
for (i = 0; i < lengthOf(list); i++) {
    name = list[i];
    if (endsWith(name, ".tif") || endsWith(name, ".tiff"))
        fileCount++;
}

fileNames  = newArray(fileCount);
fileCells  = newArray(fileCount);
fileFrames = newArray(fileCount);
fileTypes  = newArray(fileCount);

validCount = 0;
for (i = 0; i < lengthOf(list); i++) {
    name = list[i];
    if (!(endsWith(name, ".tif") || endsWith(name, ".tiff"))) continue;

    // === Extraer cellN y frame ===
    tokens = split(name, "_");
    cell = -1;
    frame = -1;
    type = "";

    for (t = 0; t < lengthOf(tokens); t++) {
        if (startsWith(tokens[t], "cell")) {
            cell = parseInt(replace(tokens[t], "cell", ""));
            if (t+1 < lengthOf(tokens)) {
                tmpFrame = replace(replace(tokens[t+1], ".tif", ""), ".tiff", "");
                frame = parseInt(tmpFrame);
            }
        }
    }

    if (cell == -1 || frame == -1) {
        print("Ignorado (no coincide formato cellN_frame): " + name);
        continue;
    }

    fileNames[validCount]  = name;
    fileCells[validCount]  = cell;
    fileFrames[validCount] = frame;
    fileTypes[validCount]  = "";
    validCount++;
}

// === Crear lista única de células ===
uniqueCells = newArray();
for (i = 0; i < validCount; i++) {
    if (isNaN(fileCells[i])) continue;
    key = "" + fileCells[i];
    found = 0;
    for (j = 0; j < lengthOf(uniqueCells); j++) {
        if (uniqueCells[j] == key) { found = 1; break; }
    }
    if (found == 0) uniqueCells = Array.concat(uniqueCells, key);
}

// === Función: quicksort para ordenar índices por fileFrames ===
function swap(arr, a, b) {
    tmp = arr[a]; arr[a] = arr[b]; arr[b] = tmp;
}
function partition(arr, left, right) {
    pivot = fileFrames[arr[floor((left+right)/2)]];
    i = left; j = right;
    while (i <= j) {
        while (fileFrames[arr[i]] < pivot) i++;
        while (fileFrames[arr[j]] > pivot) j--;
        if (i <= j) {
            swap(arr, i, j);
            i++; j--;
        }
    }
    return i;
}
function quicksort(arr, left, right) {
    if (left >= right) return;
    index = partition(arr, left, right);
    if (left < index-1) quicksort(arr, left, index-1);
    if (index < right) quicksort(arr, index, right);
}

// === Procesar cada célula ===
for (u = 0; u < lengthOf(uniqueCells); u++) {

    cellNum = parseInt(uniqueCells[u]);

    // Filtrar índices de esta célula
    indices = newArray();
    for (i = 0; i < validCount; i++) {
        if (fileCells[i] == cellNum) {
            indices = Array.concat(indices, i);
        }
    }

    // Ordenar índices por frame usando quicksort (más eficiente)
    if (lengthOf(indices) > 1) {
        quicksort(indices, 0, lengthOf(indices)-1);
    }

    print("=== Procesando célula " + cellNum + " con " + lengthOf(indices) + " frames ===");

    // === Calcular Diff² y promedio para cada j ===
    for (j = 1; j <= n; j++) {
        outDir = inputDir + "j" + j + File.separator;
        File.makeDirectory(outDir);

        diffList = newArray();

        for (f = 0; f < lengthOf(indices)-j; f++) {
            idxA = indices[f];
            idxB = indices[f+j];

            pathA = inputDir + fileNames[idxA];
            pathB = inputDir + fileNames[idxB];

            // Comprobaciones de existencia antes de abrir
            if (!File.exists(pathA)) {
                print("Archivo no encontrado, se salta: " + pathA);
                continue;
            }
            if (!File.exists(pathB)) {
                print("Archivo no encontrado, se salta: " + pathB);
                continue;
            }

            // Nombres de ventana únicos para evitar colisiones
            winA = "A_cell" + cellNum + "_f" + fileFrames[idxA];
            winB = "B_cell" + cellNum + "_f" + fileFrames[idxB];
            diffWin = "Diff_cell" + cellNum + "_f" + fileFrames[idxA] + "_vs_" + fileFrames[idxB];

            // Intento de abrir A y B; si falla, se salta el par
            open(pathA); rename(winA);
            if (isOpen(winA) == 0) {
                print("No se pudo abrir: " + pathA);
                // cerrar cualquier ventana abierta accidentalmente
                if (isOpen(winA)) close(winA);
                continue;
            }
            open(pathB); rename(winB);
            if (isOpen(winB) == 0) {
                print("No se pudo abrir: " + pathB);
                if (isOpen(winA)) close(winA);
                if (isOpen(winB)) close(winB);
                continue;
            }

            // Resta y cuadrado
            imageCalculator("Subtract create 32-bit", winA, winB);
            // La resta crea una nueva ventana con título "Result of A" o similar; renombramos a diffWin
            // Para robustez, buscamos la ventana activa y la renombramos
            titles = getList("image.titles");
            activeTitle = titles[lengthOf(titles)-1];
            selectWindow(activeTitle);
            rename(diffWin);
            selectWindow(diffWin);
            run("Square");

            outName = "cell" + cellNum + "_frame" + fileFrames[idxA] + "_vs_" + fileFrames[idxB] + ".tif";
            outPath = outDir + outName;
            // Guardar Diff
            saveAs("Tiff", outPath);
            diffList = Array.concat(diffList, outPath);

            // Cerrar ventanas A y B y Diff (dejamos solo en disco si keepDiffs==0 se borrará después)
            if (isOpen(winA)) close(winA);
            if (isOpen(winB)) close(winB);
            if (isOpen(diffWin)) close(diffWin);
            if (isOpen(outName)) close(outName);

            // Liberar memoria periódicamente
            run("Collect Garbage");
        }
        
        //print("Pasamos a hacer el stack");

        // === Promedio Z Projection (con manejo de memoria incremental) ===
        if (lengthOf(diffList) > 0) {
            // Abrir el primer diff como base del stack
            firstOpened = 0;
            for (d = 1; d < lengthOf(diffList); d++) {
                if (!File.exists(diffList[d])) {
                    print("Diff intermedio no encontrado (se ignora): " + diffList[d]);
                    continue;
                }
                if (firstOpened == 0) {
                    open(diffList[d-1]);
                    open(diffList[d]);
                    run("Images to Stack", "use");
                    firstOpened = 1;
                } else {
                    // Abrir siguiente diff, añadir a TempStack y cerrar la imagen añadida
                    open(diffList[d]);
					image=getTitle();
					// añadir al stack
					run("Concatenate...", "  title=Stack open image1=Stack image2=" + image);
                }
                // Liberar memoria entre aperturas
                run("Collect Garbage");
            }
            //print("Memoria liberada y se procede a hacer la projeccion.");

            // Seleccionar TempStack y proyectar
            if (isOpen("Stack")) {
                selectWindow("Stack");
                run("Z Project...", "projection=[Average Intensity]");
                avgOutName = outDir + "cell" + cellNum + "_DiffSquared_Average_j" + padZero(j) + ".tif";
                saveAs("Tiff", avgOutName);
                close(); // cierra la proyección
                // Cerrar TempStack si sigue abierto
                if (isOpen("Stack")) close("Stack");
            } else {
                print("No se pudo crear TempStack para célula " + cellNum + " j=" + j);
            }

            // Cerrar cualquier ventana residual
            imageTitles = getList("image.titles");
            for (d = 0; d < lengthOf(imageTitles); d++) {
                if (isOpen(imageTitles[d])) {
                    selectWindow(imageTitles[d]);
                    close();
                }
            }

            // Borrar diffs intermedios si el usuario no quiere conservarlos
            if (keepDiffs == 0) {
                for (d = 0; d < lengthOf(diffList); d++) {
                    p = diffList[d];
                    if (File.exists(p)) {
                        ok = File.delete(p);
                        if (ok == 0) print("No se pudo borrar temporal: " + p);
                    }
                }
            }

            // Liberar memoria tras cada j
            run("Collect Garbage");
        } // end if diffList > 0
    } // end for j
} // end for each cell

run("Collect Garbage");
print("=== Macro completado correctamente ===");
