function EPRx_cell_w = termo_temporalEPR(J_cell_w, D_cell_w, P_w, ...
    cellFields, subVars, N_Window, xmid_cond_w)
% Calcula EPRx(x,t) = J²/(D·P) local por bin, ventana, célula y condición.
% Retorna EPRx_cell_w{j_cond, k, w} = vector de longitud nBins_k.

nCond       = numel(subVars);
EPRx_cell_w = cell(nCond, size(J_cell_w, 2), N_Window);

for j_cond = 1:nCond
    nBins_k = numel(xmid_cond_w.(subVars{j_cond}));

    for k = 1:numel(cellFields{j_cond})
        for w = 1:N_Window
            if isempty(J_cell_w{j_cond,k,w}) || ...
                    isempty(D_cell_w{j_cond,k,w}) || ...
                    isempty(P_w{j_cond,k,w})
                EPRx_cell_w{j_cond,k,w} = nan(1, nBins_k);
                continue;
            end

            Jloc  = J_cell_w{j_cond, k, w};
            Dloc  = D_cell_w{j_cond, k, w};
            Ploc  = P_w{j_cond, k, w};

            denom = Dloc .* Ploc;
            denom(~isfinite(denom) | denom <= 1e-12) = 1e-12;

            EPRx_cell_w{j_cond,k,w} = (Jloc.^2) ./ denom;
        end
    end
end

end