

/*
 * Instructions:
 * It takes the .lif file and creates a folder with the same name 
 * as the .lif document. From the .lif document it extracts all the images
 * 
 * 
 */
// === Macro para abrir .lif, dividir canales, ajustar contraste y pasar a grises ===
run("Close All");
run("Collect Garbage"); // libera memoria de imágenes previas

// Reiniciar variables
nImgs = 0;
title = "";

//Cell/spheroid
Dialog.create("Tipo de experimento");
Dialog.addNumber("Escribe 0 para Single Cell, 1 para Spheroid:", 0);
Dialog.show();
tipoNum = Dialog.getNumber();

if (tipoNum == 1)
    tipo = "spheroid";
else
    tipo = "single";

// Seleccionar archivo .lif
lifFile = File.openDialog("Selecciona el archivo .lif");
if (lifFile == "") exit("No se seleccionó ningún archivo.");

// Abrir archivo con Bio-Formats Importer como Hyperstack, todos los series y canales
run("Bio-Formats Importer",
    "open=[" + lifFile + "] autoscale color_mode=Grayscale open_all_series view=Hyperstack stack_order=XYCZT ");

// Obtener carpeta donde está el archivo
dir = File.getParent(lifFile);

// Crear subcarpeta "exported_images" dentro de la carpeta del archivo
saveDir = dir + File.separator + "exported_images" + File.separator;
File.makeDirectory(saveDir);

nImgs = nImages();
list = newArray();

for (i = 1; i <= nImgs; i++) {
    selectImage(i);
    title = getTitle();
    list = Array.concat(list, title); // agrega al arreglo
}


// Procesar cada ventana: ajustar contraste y pasar a 8-bit (grises)
for (i = 0; i < lengthOf(list); i++) {
	
	//Progress bar
	progreso = (i+1) * 100 / lengthOf(list);
    showProgress(i+1, lengthOf(list));
    print("▶ Serie " + (i+1) + "/" + lengthOf(list) + "  (" + progreso + "%)");

    selectWindow(list[i]);
    title = getTitle();              // Hyperstack
    print("Procesando serie: " + title);
    
    // Dividir canales del hyperstack
    run("Split Channels");

    // Procesar canales C1 y C2 en un solo ciclo
    canales = newArray("C1-", "C2-");
    canalNum = newArray("ch00", "ch01");

    for (c = 0; c < 2; c++) {

        // Nombre esperado del canal
        winName = canales[c] + title;

        // Asegurar que existe
        if (!isOpen(winName)) {
            print("⚠ No se encontró ventana: " + winName);
            continue;
        }

        selectWindow(winName);
        stack = getTitle();             // C1-NOMBRE- Series000X
		print("Stack to split into images: " + stack);
        parts = split(stack, "-");      // 0=CX, 1=Nombre, 2= Series00X
        subparts = split(parts[1], "."); 
        Slices = nSlices();             // Número de imágenes Z
		print("With n Slices: " + Slices);

        // Divide el stack por slices
        run("Stack to Images");
        
        // =========================
        // Procesamiento según tipo
        // =========================
        if (tipo == "spheroid") {

            // Extraer número de spheroid desde "sphX"
            idx = indexOf(parts[2], "sph");
            if (idx >= 0) {
                numStart = idx + lengthOf("sph");
                sphStr = "";
                for (k = numStart; k < lengthOf(parts[2]); k++) {
                    ch = substring(parts[2], k, k+1);
                    if (ch >= "0" && ch <= "9") sphStr = sphStr + ch;
                    else break;
                }
                sphNum = parseInt(sphStr);
            } else {
                print("⚠ No se encontró 'sph#' en: " + parts[2]);
                sphNum = 0;
            }

            // Detectar BG
            isBG = indexOf(parts[2], "BG") >= 0 || indexOf(parts[2], "bg") >= 0;

            // Detectar posición
            pos = "";
            if (indexOf(parts[2], "arriba") >= 0) pos = "arriba";
            else if (indexOf(parts[2], "abajo") >= 0) pos = "abajo";
            else if (indexOf(parts[2], "centro") >= 0) pos = "centro";
        } else {
            // Single cell
            startIndex = indexOf(parts[2], "Series") + lengthOf("Series");
            numStr = substring(parts[2], startIndex, startIndex + 3);
            cellNum = parseInt(numStr);
            isBG = indexOf(parts[2], "BG") >= 0 || indexOf(parts[2], "bg") >= 0;
        }

        // Guardar cada slice
        for (j = 1; j <= Slices; j++) {

            formatted = IJ.pad(j, 4);  // Pasa j a número de 4 dígitos
            imgTitle = canales[c] + subparts[0] + "-" + formatted;

            if (isOpen(imgTitle)) {
                selectWindow(imgTitle);
                print("Working with image: " + imgTitle);
            } else {
                print("⚠ No se encontró imagen: " + imgTitle);
                continue;
            }

            // Construir nombre de salida
            if (tipo == "spheroid") {
                outName = subparts[0] + "_sph" + sphNum;
                if (isBG) outName = outName + "_BG";
                if (pos != "") outName = outName + "_" + pos;
                outName = outName + "_" + formatted + "_" + canalNum[c] + ".tif";
            } else {
                // Single cell
				outName = subparts[0] + "_cell" + cellNum + "_" + formatted + "_" + canalNum[c] + ".tif";
				if (isBG) outName = subparts[0] + "_BG_" + formatted + "_" + canalNum[c] + ".tif";
            }

            saveAs("Tiff", saveDir + outName);
            close(imgTitle);
            close(outName);
        }
        if (isOpen(winName)) close(winName);
    }
    if (isOpen(list[i])) close(list[i]);
    run("Collect Garbage");
}

// Mensaje de finalización
print("✅ Procesamiento completado: todos los stacks ajustados y convertidos a gris.");
run("Collect Garbage");