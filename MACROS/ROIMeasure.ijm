run("Close All");
run("Collect Garbage"); // libera memoria de imágenes previas

// -----------------------------------------------
// APLICAR ROI PREHECHO A TODAS LAS IMÁGENES
// -----------------------------------------------

// Pide al usuario el ROI file (.roi o .zip)
roiPath = File.openDialog("Selecciona el archivo ROI (.roi o .zip)");
if (roiPath=="") exit("No se seleccionó ROI");

// Cargar el ROI o ROI Manager
if (endsWith(roiPath, ".roi")) {
    roiManager("reset");
    roiManager("Open", roiPath);
}
else if (endsWith(roiPath, ".zip")) {
    roiManager("reset");
    roiManager("Open", roiPath);
} else {
    exit("Archivo ROI no válido.");
}

// Pide el folder de las imágenes
folder = getDirectory("Selecciona el folder con imágenes");
if (folder=="") exit("No se seleccionó folder");

// Lista de archivos
list = getFileList(folder);

// Crear tabla para las mediciones
run("Clear Results");

// Analizar cada imagen
for (i = 0; i < list.length; i++) {

    path = folder + list[i];

    // Abrir solo archivos de imagen
    if (endsWith(path, ".tif") || endsWith(path, ".tiff") || endsWith(path, ".jpg") 
        || endsWith(path, ".png") || endsWith(path, ".bmp") || endsWith(path, ".nd2")) {

        open(path);

        // Aplicar todas las ROIs del ROI Manager
        roiManager("select", 0);   // si solo hay 1 ROI
        // Si hay varias ROIs, activar esta línea:
        // roiManager("Select All");

        // Hacer medición
        run("Measure");

        // Cerrar imagen
        close();
    }
}

// Guardar resultados
saveAs("Results", folder + "Resultados_medidas.csv");

print("Proceso completado. Resultados guardados en:");
print(folder + "Resultados_medidas.csv");
