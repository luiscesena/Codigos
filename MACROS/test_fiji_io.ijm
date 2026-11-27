run("Close All");
run("Collect Garbage");
setBatchMode(true);

args = getArgument();
print("ARGS = " + args);

cellDir = args;
if (cellDir == "") exit("No se recibió cellDir");

if (!endsWith(cellDir, File.separator))
    cellDir = cellDir + File.separator;

print("cellDir = " + cellDir);

list = getFileList(cellDir);
print("Número total de entradas en carpeta = " + list.length);

outDir = cellDir + "TEST_OUTPUT" + File.separator;
if (!File.exists(outDir))
    File.makeDirectory(outDir);

found = 0;

for (i = 0; i < list.length; i++) {
    name = list[i];
    print("Entrada " + i + ": " + name);

    if (endsWith(name, ".tif") || endsWith(name, ".tiff")) {
        found = 1;
        fullPath = cellDir + name;
        print("Abriendo: " + fullPath);
        open(fullPath);

        title = getTitle();
        print("Imagen abierta: " + title);

        savePath = outDir + "test_copy.tif";
        print("Guardando en: " + savePath);
        saveAs("Tiff", savePath);

        close();
        break;
    }
}

if (found == 0)
    exit("No se encontró ningún TIFF en la carpeta.");

print("TEST FINALIZADO");
setBatchMode(false);