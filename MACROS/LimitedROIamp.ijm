run("Close All");
run("Collect Garbage");
// 1. Abrir Imagen y calibrar
pathImagen = File.openDialog("1. Selecciona la IMAGEN");
open(pathImagen);
originalID = getImageID();
getVoxelSize(pixelWidth, pixelHeight, pixelDepth, unit);

// 2. Abrir ROIs y limpiar Manager
if (isOpen("ROI Manager")) { roiManager("reset"); }
else { run("ROI Manager..."); }

pathROI = File.openDialog("2. Selecciona el ROI a AMPLIAR");
roiManager("Open", pathROI); // Índice 0: El que vamos a ampliar
roiManager("Select", 0);
roiManager("Rename", "Original");

pathLim = File.openDialog("3. Selecciona el ROI LÍMITE");
roiManager("Open", pathLim); // Índice 1: La frontera
roiManager("Select", 1);
roiManager("Rename", "Frontera");

// --- SISTEMA DE REFERENCIA (CRUZ X/Y) ---
// Calculamos el centro del ROI original para situar la guía
roiManager("Select", 0);
getSelectionBounds(xc, yc, widthc, heightc);
centerX = xc + (widthc / 2);
centerY = yc + (heightc / 2);

reglaMicras = 20; // Tamaño de la cruz de referencia
reglaPixels = reglaMicras / pixelWidth;

// Dibujamos la cruz como Overlay (no afecta a los píxeles)
makeLine(centerX - (reglaPixels/2), centerY, centerX + (reglaPixels/2), centerY);
run("Add Selection...", "stroke=red width=2 name=EjeX");
makeLine(centerX, centerY - (reglaPixels/2), centerX, centerY + (reglaPixels/2));
run("Add Selection...", "stroke=red width=2 name=EjeY");
run("Select None");

// 3. Preguntar ampliación
expandValue = getNumber("La cruz roja mide " + reglaMicras + " " + unit + ".\n¿Cuánto quieres ampliar?", 10.0);
expandPixels = expandValue / pixelWidth;

// Quitar la cruz antes de procesar para que no estorbe
run("Remove Overlay");

// 4. PROCESO DE MORFOLOGÍA (Distance Map)
run("Options...", "binary=8-bit edm=32-bit"); 

// Creamos la máscara a partir del ROI Original (Índice 0)
roiManager("Select", 0);
run("Create Mask");
maskID = getImageID();
run("Invert"); 
run("Distance Map");

// Aplicar umbral de expansión
setThreshold(0, expandPixels);
setOption("BlackBackground", true);
run("Convert to Mask");

// 5. RECORTE POR LÍMITE (Usando el ROI de la frontera - Índice 1)
roiManager("Select", 1); 
run("Make Inverse"); 
run("Clear", "slice"); 
run("Select None");

// 6. CREAR ROI FINAL
run("Create Selection");
if (selectionType() == -1) { 
    // Si la expansión fue tan grande que llenó todo el límite
    roiManager("Select", 1); 
}

roiManager("Add"); // El nuevo ROI es el índice 2
roiManager("Select", 2);
roiManager("Rename", "Resultado_Final");

// 7. GUARDAR
dir = File.getParent(pathROI); 
nombreFinal = replace(File.getName(pathROI), ".roi", "") + "_exp_" + expandValue + unit + ".roi";
roiManager("Select", 2);
roiManager("Save", dir + File.separator + nombreFinal);

// 8. LIMPIEZA Y VISUALIZACIÓN
selectImage(maskID);
close(); // Cerramos la máscara negra

selectImage(originalID);
roiManager("Select", newArray(0, 1, 2)); // Mostramos Original, Límite y Resultado
roiManager("Show All");
close("*"); // Cerramos la máscara negra

print("--- PROCESO TERMINADO ---");
print("Se guardó: " + nombreFinal);