// =============================
//    CONFIGURACIÓN INICIAL
// =============================

/*
 * Instructions:
 * At the beggining you have to indicate whether you are going to analize
 * spheroids or single cells. You can't analize a folder with both. Then 
 * you need to select the "Macro3". The code couples all the images "ch00" 
 * with its "ch01". It works with the BG images too.  
 * Ideally you should treat the outcoming images from "DescomposicionLif"
 * because it was made with that name format in mind. 
 * The outcoming images are stored in a subfolder and follow the template:
 * 
 * singlecells: <Foldername>_cell<X>_<Photo Number>.tif
 * 
 * spheroids: <Foldername>_sph<X>_<arriba/abajo/centro>_<Photo Number>.tif
 * 
 */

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


// Detecta si un nombre de archivo contiene BG en el patrón esperado
function isBackground(name) {
    // Convertir a minúsculas por seguridad
    lower = toLowerCase(name);

    // Revisar si contiene "_bg_"
    if (indexOf(lower, "_bg_") != -1)
        return true;
    else
        return false;
}



// =============================
//    CONFIGURACIÓN INICIAL
// =============================


run("Close All");
run("Collect Garbage"); // libera memoria de imágenes previas


//Cell/spheroid
Dialog.create("Tipo de experimento");
Dialog.addNumber("Escribe 0 para Single Cell, 1 para Spheroid:", 0);
Dialog.show();
tipoNum = Dialog.getNumber();

if (tipoNum == 1)
    tipo = "spheroid";
else
    tipo = "single";

// Seleccionar carpeta con imágenes
dir = getDirectory("Elige carpeta con las imágenes TIFF");
list = getFileList(dir);
Array.sort(list);


// Carpeta de salida
outputDir = dir + "Output" + File.separator;
File.makeDirectory(outputDir);

// Seleccionar Macro3
macro3 = File.openDialog("Selecciona Macro3");
if (macro3=="") exit("No seleccionaste Macro3.");

// Nombre de la carpeta sin espacios
folderName = File.getName(dir);
folderName = replace(folderName, " ", "");

// =============================
//   VARIABLES DE CONTROL
// =============================
currentGroup = "";   // cell1, cell2  OR  sph1_abajo, sph1_arriba
cellID = 1;          // para single cell
sphID  = 1;          // para spheroids (sph1, sph2...)
fotoID = 0;
currentplace="";
currentspheroid="";
// =============================
//      PROCESAMIENTO
// =============================
for (i = 0; i < list.length; i++) {
    name = list[i];

    // Only process TIFF
    if (!(endsWith(name,".tif") || endsWith(name,".tiff")))
        continue;

    // Channel 0 only
    if (!(endsWith(name,"_ch00.tif") || endsWith(name,"_ch00.tiff")))
        continue;

    // Quitamos _ch00
    base = replace(name, "_ch00.tif", "");
    base = replace(base, "_ch00.tiff", "");

    // =============================
    //   DETECCIÓN DE CAMBIO DE CELL/SPH
    // =============================
    if (tipo == "single") {
        // ---------- SINGLE CELLS ----------
        // Formato: single_cells_cell1_0001
        tokens = split(base, "_");  // ["single","cells","cell1","0001"] SINGLE SERIA TOKEN[0]
        group = tokens[6];          // cell1, cell2...
    } else {
    	if (isBackground(base)) {
    		// Formato: spheroids_<TextoExtra>_sph1_<BG>_abajo_0001
    		tokens = split(base, "_");  // ["spheroids",<TextoExtra>,"sph1","abajo","0001"]
        	spheroide= tokens [2];//sph1
        	place = tokens [4]; // abajo
        	group = spheroide + "_" + "BG" + "_"+  place; //sph1_abajo 
    		
    	}else {

        // ---------- SPHEROIDS ----------
        // Formato: spheroids_<TextoExtra>_sph1_abajo_0001
        tokens = split(base, "_");  // ["spheroids",<TextoExtra>,"sph1","abajo","0001"]
        spheroide= tokens [2];//sph1
        place = tokens [3]; // abajo
        group = spheroide + "_" + place; //sph1_abajo 
    	}
    }

    // Si es primera imagen
    if (currentGroup == "") {
        currentGroup = group;
    }
    if (tipo=="spheroid"){
    	if (currentplace =="")
    		currentplace=place;
    	if (currentspheroid =="")
    		currentspheroid=spheroide;
    }

    // Detectar cuando se pasa a la siguiente cell/sph
    if (group != currentGroup) {
        if (tipo == "single") {
            cellID++;
        } else {
        	if (place != currentplace){
        		currentplace=place;
        	}
        	if (spheroide != currentspheroid){
           		 sphID++;
        		 currentspheroid=spheroide;
        	}
        }
        fotoID = 0;
        currentGroup = group;
        
    }

    // =============================
    //      Buscar canal 1
    // =============================
    ch01 = base + "_ch01.tif";
    if (!File.exists(dir + ch01))
        ch01 = base + "_ch01.tiff";
    if (!File.exists(dir + ch01)) {
        print("⚠ No encontré ch01 para: " + name);
        print(dir+ch01);
        continue;
    }

    // =============================
    //      Abrir imágenes
    // =============================
    open(dir + name);  rename("Green");
    open(dir + ch01);  rename("RED");

    // Ejecutar Macro3
    runMacro(macro3);

    // La salida debe ser "FINAL"
    selectWindow("FINAL");

    // Contar foto
    fotoID++;

    // =============================
    //      Guardado FINAL
    // =============================
    if (tipo == "single") {
        // SINGLE CELL
        newName = folderName + "_cell" + cellID + "_" + padZero(fotoID) + ".tif";
    } else {
        // SPHEROIDS
        newName = folderName +"_" + group + "_" + padZero(fotoID) + ".tif";
    }

    saveAs("Tiff", outputDir + newName);

    close();
    close("Green");
    close("RED");
}

print("✅ Macro terminado correctamente.");
