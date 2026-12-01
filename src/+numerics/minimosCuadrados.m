function aj = minimosCuadrados(t, y, base)
%MINIMOSCUADRADOS  Ajuste por ecuaciones normales A'*A*c = A'*y resueltas con Cholesky.
%
%   aj = numerics.minimosCuadrados(t, y, base)
%
%   Los días sin dato (y = NaN) se descartan: el ajuste usa solo las observaciones
%   que existen, por eso no hace falta rellenar los vacíos antes de ajustar.
%   Las columnas de A se escalan por su norma antes de formar A'*A (equilibrado),
%   lo que reduce el número de condición del sistema normal.
%
%   Entradas:
%     t    : tiempos de las observaciones (días)
%     y    : observaciones (puede tener NaN)
%     base : tipo de modelo (ver numerics.matrizDiseno); por defecto "cuad_estacional"
%
%   Salidas:
%     aj.coef  : coeficientes del modelo (k x 1)
%     aj.rmse  : raíz del error cuadrático medio de los residuos
%     aj.r2    : coeficiente de determinación
%     aj.f     : function handle del modelo ajustado, vectorizado: aj.f(t)
%     aj.base  : base usada
%     aj.n     : número de observaciones usadas
%     aj.cond  : número de condición estimado de la matriz normal escalada
%
%   Errores:
%     numerics:tamanosDistintos   t e y no tienen la misma cantidad de elementos
%     numerics:pocosDatos         hay menos observaciones que coeficientes
%
%   Complejidad: O(m*k^2 + k^3), con m observaciones y k coeficientes

if nargin < 3
    base = "cuad_estacional";
end
t = double(t(:));
y = double(y(:));
if numel(t) ~= numel(y)
    error('numerics:tamanosDistintos', 't e y deben tener la misma cantidad de elementos.');
end

validos = ~isnan(y) & ~isnan(t);
t = t(validos);
y = y(validos);

A = numerics.matrizDiseno(t, base);
[m, k] = size(A);
if m < k
    error('numerics:pocosDatos', ...
        'Se necesitan al menos %d observaciones para la base "%s" (hay %d).', k, string(base), m);
end

% Equilibrado de columnas: A*D tiene columnas de norma 1
d = sqrt(sum(A.^2, 1));
d(d == 0) = 1;
As = A ./ d;

M = As' * As;
v = As' * y;
[cs, L] = numerics.cholesky(M, v);
coef = cs ./ d';

res = y - A * coef;
ssRes = sum(res.^2);
ssTot = sum((y - mean(y)).^2);

aj.coef = coef;
aj.rmse = sqrt(ssRes / m);
if ssTot > 0
    aj.r2 = 1 - ssRes / ssTot;
else
    aj.r2 = 1;
end
aj.f = @(tt) reshape(numerics.matrizDiseno(tt, base) * coef, size(tt));
aj.base = string(base);
aj.n = m;
aj.cond = (max(diag(L)) / min(diag(L)))^2;
end
