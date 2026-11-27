function [data_clean, logT] = termo_maskSpikes(data, umbral, rhoMax, maskBorde, zMin, ventana)
if nargin < 2, umbral = 8;       end
if nargin < 3, rhoMax = 0.3;     end
if nargin < 4, maskBorde = true; end
if nargin < 5, zMin = 20;        end
if nargin < 6, ventana = 10;     end

data_clean = data;
sub   = data.Anisotropy;
conds = sub.Properties.VariableNames;
filas = {};

for kk = 1:numel(conds)
    Tcells = sub.(conds{kk});
    flds   = Tcells.Properties.VariableNames;
    flds   = flds(startsWith(flds,'cell'));

    for ii = 1:numel(flds)
        c  = Tcells.(flds{ii});
        Tc = c{1};
        x  = Tc.Mean(:);
        n  = numel(x);

        r = nan(n,1);
        for f = 1:n
            idx = max(1,f-2):min(n,f+2);
            idx(idx==f) = [];
            r(f) = x(f) - median(x(idx));
        end
        sig  = 1.4826*mad(r,1);
        cand = find(abs(r) > umbral*sig);
        z    = abs(r(cand))/sig;

        tipos = cell(numel(cand),1);
        for q = 1:numel(cand)
            f = cand(q);
            if f==1 || f==n
                tipos{q} = 'borde';
            elseif abs(x(f+1)-x(f-1))/abs(r(f)) <= rhoMax
                tipos{q} = 'pico_vuelve';
            else
                tipos{q} = 'cambio_no_vuelve';
            end
        end
        noVuelve = cand(strcmp(tipos,'cambio_no_vuelve'));

        for q = 1:numel(cand)
            f = cand(q);
            cerca = any(abs(noVuelve - f) <= ventana & noVuelve ~= f);
            switch tipos{q}
                case 'borde'
                    enmascara = maskBorde && z(q) >= zMin;
                case 'pico_vuelve'
                    enmascara = z(q) >= zMin && ~cerca;
                otherwise
                    enmascara = false;
            end
            if enmascara, Tc.Mean(f) = NaN; end
            filas(end+1,:) = {conds{kk}, flds{ii}, f, r(f), z(q), ...
                tipos{q}, enmascara}; %#ok<AGROW>
        end

        c{1} = Tc;
        Tcells.(flds{ii}) = c;
    end
    sub.(conds{kk}) = Tcells;
end

data_clean.Anisotropy = sub;
logT = cell2table(filas, 'VariableNames', ...
    {'Condicion','Celula','Frame','Residuo','ZResiduo','Tipo','Enmascarado'});
end