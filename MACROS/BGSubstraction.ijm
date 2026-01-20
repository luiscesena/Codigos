// ==BG EXTRACTION ===============================================

/*

* Instructions: 
* You need to select the folder where to work.
* The code takes just one image as BG and substract the values of it 
* from all the images in such a folder. Inside of the same folder it creates
* a subfolder with the outcoming images. 
*	-With single cell:
*			°If you have a BG per cell, store all the images from the same
*			cell with its own BG in the same folder and then run the code.
*			If you have the same BG for all the images, you can easily store
*			all the cells in the same folder with the BG and then run the 
*			code.
*	-With Spheroids:
*			°You have to creat a folder per spheroid and per location, this
*			a folder "sph1" with 3 subfolders "abajo", "arriba" and "centro".
*			Each of this subfolders will have all the images corresponding
*			to sph1 and abajo/arriba/centro, and their corresponding BG. 
*/
run("Close All");
run("Collect Garbage");

// ----------------------------------------
// Select Folder
// ----------------------------------------
inputDir = getDirectory("Selecciona la carpeta con imágenes:");
if (inputDir == "") exit("No seleccionaste carpeta.");

// Create folder "Without BG"
outputDir = inputDir + "Without BG" + File.separator;
File.makeDirectory(outputDir);

// ----------------------------------------
//  Select BG image
// ----------------------------------------
bgPath = File.openDialog("Selecciona la imagen de BACKGROUND");
if (bgPath == "") exit("No seleccionaste imagen de background.");

// Open BG
open(bgPath);
bgTitle = getTitle();

// Turn into 32-bit 
selectWindow(bgTitle);
run("32-bit");
bgImage = getImageID();

// ----------------------------------------
// Process each image of the folder 
// ----------------------------------------
list = getFileList(inputDir);

for (i = 0; i < list.length; i++) {

	// skip subfolders
	if (File.isDirectory(inputDir + list[i])) continue;

	print("Procesando: " + list[i]);

	// Open image
	open(inputDir + list[i]);
	currentTitle = getTitle();

	// turn into 32-bit
	run("32-bit");

	// substract BG
	imageCalculator("Subtract create", currentTitle, bgTitle);

	// New image
	resultTitle = "Result of " + currentTitle;

	// Store it 
	savePath = outputDir + list[i];
	saveAs("Tiff", savePath);

	print("→ Guardado en: " + savePath);

	// Close images
	close(currentTitle);
	close(resultTitle);
}

close(bgTitle);

print("----------------------------------------------------");
print("   ✔ Procesamiento completado");
print("   ✔ Todas las imágenes se guardaron en:");
print("     " + outputDir);
print("----------------------------------------------------");
