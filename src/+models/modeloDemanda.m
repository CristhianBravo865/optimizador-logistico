function dem = modeloDemanda(demandaTbl, base)
%MODELODEMANDA  Ajusta la curva de demanda de cada punto de venta (etapa 1 del pipeline).
%
%   dem = models.modeloDemanda(demandaTbl, base)
%
%   Para cada tienda se toman sus registros (dia, unidades) y se ajusta
%   d(t) con numerics.minimosCuadrados. Los días sin registro (NaN) no entran al ajuste.
%
%   Entradas:
%     demandaTbl : tabla dia, nodo, unidades (puede tener vacíos)
%     base       : tipo de modelo (ver numerics.matrizDiseno); por defecto "cuad_estacional"
%
%   Salidas:
%     dem : struct array, uno por tienda, con campos
%           nodo        id de la tienda
%           ajuste      salida de numerics.minimosCuadrados (coef, rmse, r2, f, ...)
%           nDatos      registros usados en el ajuste
%           nFaltantes  días sin registro
%           diaMin      primer día con registro
%           diaMax      último día con registro
%
%   Complejidad: O(tiendas * (m*k^2 + k^3))

if nargin < 2 || isempty(base)
    base = "cuad_estacional";
end
nodosDem = unique(string(demandaTbl.nodo), 'stable');
dem = struct('nodo', {}, 'ajuste', {}, 'nDatos', {}, 'nFaltantes', {}, 'diaMin', {}, 'diaMax', {});
for i = 1:numel(nodosDem)
    filas = string(demandaTbl.nodo) == nodosDem(i);
    t = demandaTbl.dia(filas);
    y = demandaTbl.unidades(filas);
    aj = numerics.minimosCuadrados(t, y, base);
    dem(i).nodo = nodosDem(i);
    dem(i).ajuste = aj;
    dem(i).nDatos = aj.n;
    dem(i).nFaltantes = sum(isnan(y));
    dem(i).diaMin = min(t(~isnan(y)));
    dem(i).diaMax = max(t(~isnan(y)));
end
end
