function histogramas(data)

    fixed = data.Anisotropy.Fixed;
    flds = fieldnames(fixed);
    isCellField = startsWith(flds, 'cell');
    cellFields = flds(isCellField);
    
    % Preallocate a cell array to hold the Mean arrays and track numeric lengths
    means = cell(numel(cellFields),1);
    for k = 1:numel(cellFields)
        f = fixed.(cellFields{k});
        
    end



end
