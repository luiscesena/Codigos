// Macro para renombrar con formato complejo: Single_Cell_fixed_20points_BG_index
macro "Renombrar BG a Single Cell" {
    dir = getDirectory("Selecciona la carpeta");
    list = getFileList(dir);
    count = 0;

    setBatchMode(true); // Procesa más rápido sin abrir ventanas
    for (i = 0; i < list.length; i++) {
        filename = list[i];
        
        // Comprobamos si empieza por BG_ o _BG_
        if (startsWith(filename, "BG_") || startsWith(filename, "_BG_")) {
            
            // Usamos Regex para extraer el último número antes de la extensión
            // Busca uno o más dígitos ([0-9]+) seguidos del punto de la extensión
            index = replace(filename, ".*_([0-9]+)\\..*", "$1");
            
            // Extraemos la extensión original (por ejemplo .tif o .jpg)
            dotIndex = lastIndexOf(filename, ".");
            ext = substring(filename, dotIndex);

            // Verificamos que realmente se extrajo un número
            if (matches(index, "[0-9]+")) {
                newName = "Single_Cell_single_20points_BG_" + index + ext;
                
                oldPath = dir + filename;
                newPath = dir + newName;
                
                result = File.rename(oldPath, newPath);
                
                if (result) {
                    print("Original: " + filename + " -> Nuevo: " + newName);
                    count++;
                }
            }
        }
    }
    setBatchMode(false);
    
    if (count > 0) {
        print("--- Finalizado: " + count + " archivos renombrados ---");
    } else {
        print("No se encontraron archivos que coincidieran con el patrón.");
    }
}