function idxBins = termo_binTrajectories(x0, edges_cond, subVars, cellFields)
% Para cada condición k y bin b, obtiene los índices de x0{k,i}
% que caen en el intervalo [edges(b), edges(b+1)).
% Retorna idxBins{k}{b}{i} = índices de la célula i en el bin b.

idxBins = cell(numel(subVars), 1);

for k = 1:numel(subVars)
    edges_k = edges_cond.(subVars{k});
    nBins_k = numel(edges_k) - 1;
    bins_k  = cell(nBins_k, 1);

    for b = 1:nBins_k
        eL = edges_k(b);
        eR = edges_k(b+1);
        idxPerCondition = cell(1, numel(cellFields{k}));

        for i = 1:numel(cellFields{k})
            xi = x0{k,i};
            if isempty(xi)
                idxPerCondition{i} = [];
                continue;
            end
            if b < nBins_k
                idxPerCondition{i} = find(xi >= eL & xi < eR);
            else
                idxPerCondition{i} = find(xi >= eL & xi <= eR);
            end
        end
        bins_k{b} = idxPerCondition;
    end
    idxBins{k} = bins_k;
end

end