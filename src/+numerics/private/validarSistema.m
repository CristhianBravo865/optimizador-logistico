function [A, b, x, tol, maxIter] = validarSistema(A, b, x0, tol, maxIter)
%VALIDARSISTEMA  Revisa las entradas de los métodos iterativos y completa los valores por defecto.
%   Por defecto: x0 = ceros, tol = 1e-10 (residuo relativo), maxIter = 10000.

n = size(A, 1);
if size(A, 2) ~= n
    error('numerics:noCuadrada', 'La matriz debe ser cuadrada.');
end
b = double(b(:));
if numel(b) ~= n
    error('numerics:noCuadrada', 'b debe tener %d elementos.', n);
end
if any(diag(A) == 0)
    error('numerics:diagonalCero', 'La diagonal tiene ceros: el método no se puede aplicar.');
end
if nargin < 3 || isempty(x0), x0 = zeros(n, 1); end
if nargin < 4 || isempty(tol), tol = 1e-10; end
if nargin < 5 || isempty(maxIter), maxIter = 10000; end
x = double(x0(:));
if numel(x) ~= n
    error('numerics:noCuadrada', 'x0 debe tener %d elementos.', n);
end
if tol <= 0 || maxIter < 1 || maxIter ~= fix(maxIter)
    error('numerics:parametroInvalido', 'tol debe ser positiva y maxIter un entero >= 1.');
end
A = double(full(A));
end
