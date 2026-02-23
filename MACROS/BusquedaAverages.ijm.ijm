// Macro de Fiji para:
// 1) Pedir carpeta principal
// 2) Crear carpeta "Averages" dentro de ella
// 3) Recorrer todas las subcarpetas buscando archivos con "Average" en el nombre
// 4) Copiar/mover esas imágenes a la carpeta "Averages" sin cambiar el nombre

// === AJUSTE: mover o copiar ===
// Si quieres COPIAR, deja File.copy.
// Si quieres MOVER, cambia File.copy por File.rename.

main();

function main() {
    // 1) Pedir carpeta principal
    dir = getDirectory("Elige la carpeta principal");

    if (dir == "null") {
        exit("No se ha elegido carpeta.");
    }

    // Asegurarse de que termina con "/"
    if (!endsWith(dir, "/"))
        dir = dir + "/";

    // 2) Crear carpeta "Averages" dentro de la carpeta principal
    averagesDir = dir + "Averages/";
    File.makeDirectory(averagesDir);

    // 3) Recorrer recursivamente
    listFilesRecursively(dir, averagesDir);
     print("Macro Terminado ");
}

function listFilesRecursively(currentDir, averagesDir) {
    list = getFileList(currentDir);

    for (i = 0; i < list.length; i++) {
        path = currentDir + list[i];

        if (endsWith(list[i], "/")) {
            // Es una subcarpeta
            // Evitar volver a entrar en la carpeta Averages
            if (path != averagesDir) {
                listFilesRecursively(path, averagesDir);
            }
        } else {
            // Es un archivo
            if (indexOf(list[i], "Average") != -1) {
                origen = path;
                destino = averagesDir + list[i];

                // COPIAR
                File.copy(origen, destino);

                // Si prefieres mover:
                // File.rename(origen, destino);

                print("Copiado: " + origen + " -> " + destino);
            }
        }
    }
}

