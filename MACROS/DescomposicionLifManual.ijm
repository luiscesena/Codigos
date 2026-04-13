// === Macro para tratar hyperstacks.lif, dividir canales y guardar en formato correcto ===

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


// Seleccionar carpeta donde crear "exported_images"
baseDir = getDirectory("Selecciona la carpeta base para exportar:");
if (baseDir == "") exit("No seleccionaste carpeta.");

// Crear carpeta "exported_images" dentro de la carpeta elegida
saveDir = baseDir + "exported_images" + File.separator;
File.makeDirectory(saveDir);

// Obtener lista de imágenes abiertas
list=getList("image.titles");
if (nImgs == "") exit("No hay imágenes abiertas.");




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
        
        // Buscar dónde termina "Series"
		startIndex = indexOf(parts[2], "Series") + lengthOf("Series");

		// Tomar los siguientes 3 dígitos (puede adaptarse si hay más)
		numStr = substring(parts[2], startIndex, startIndex + 3);

		// Convertir a número
		cellNum = parseInt(numStr);
        //print(parts[2]);
        print("CellNum: " + cellNum);

        // Guardar cada slice
        for (j = 1; j <= Slices; j++) {

            formatted = IJ.pad(j, 4);  // Pasa j a numero de 4 digitos
            imgTitle = canales[c] + subparts[0] + "-" + formatted;
            

            if (isOpen(imgTitle)) {
                selectWindow(imgTitle);
                print("Working with image: " + imgTitle);
            } else {
                print("⚠ No se encontró imagen: " + imgTitle);
                continue;
            }

           isBG = indexOf(parts[2], "BG") >= 0;

			// Si el nombre contiene BG
            if (isBG) {
            	if (tipo=="spheroid") {
				subparts2=split(parts[2], "_");
  		    	// Obtener todo lo que está después del prefijo (subparts[0])
            	resto = replace(parts[2], subparts2[0], "");

            	// BG usa todo el nombre original (menos el prefijo)
            	outputName = subparts[0] + resto + "_" + formatted + "_" + canalNum[c] + ".tif";
            	}
            	else {// single cell
					outputName = subparts[0] + "_BG_" + formatted + "_" + canalNum[c] + ".tif";
            	}

           } 
           else {

   		   	   if (tipo == "spheroid") {
   		   	   		subparts2=split(parts[2],"_");
       		   		outputName = subparts[0] + "_" + subparts2[1] + "_"
                     + subparts2[2] +"_" + formatted + "_" 
                     + canalNum[c] + ".tif";
   			   } 
   			   else { // single cell
        			outputName = subparts[0] + "_cell" + cellNum
                     + "_" + formatted + "_" + canalNum[c] + ".tif";
   				}
			}

            saveAs("Tiff", saveDir + outputName);
            close(imgTitle);
            close(outputName);
        }
        if (isOpen(winName))
     		close(winName);
    }
    if (isOpen(list[i]))
 	 	close(list[i]);
    run("Collect Garbage");
}


// Mensaje de finalización
print("✅ Procesamiento completado: todos los stacks ajustados y convertidos a gris.");
run("Collect Garbage"); // libera memoria de imágenes previas