function r = gaussSeidel(A, b, x0, tol, maxIter)
%GAUSSSEIDEL  Método iterativo de Gauss-Seidel para A*x = b.
%
%   r = numerics.gaussSeidel(A, b, x0, tol, maxIter)
%
%   x_i^(k+1) = ( b_i - sum_{j<i} a_ij * x_j^(k+1) - sum_{j>i} a_ij * x_j^(k) ) / a_ii
%   Usa cada componente nueva apenas se calcula. Converge si A es simétrica definida
%   positiva o diagonal dominante.
%
%   Entradas:
%     A : matriz n x n sin ceros en la diagonal
%     b : vector n x 1
%     x0 : aproximación inicial (por defecto ceros)
%     tol : tolerancia del residuo relativo (por defecto 1e-10)
%     maxIter : máximo de iteraciones (por defecto 10000)
%
%   Salidas:
%     r : struct con los mismos campos que numerics.jacobi; r.metodo = "gaussSeidel"
%
%   Errores:
%     numerics:noCuadrada, numerics:diagonalCero, numerics:parametroInvalido
%
%   Complejidad: O(n^2) por iteración

if nargin < 3, x0 = []; end
if nargin < 4, tol = []; end
if nargin < 5, maxIter = []; end
[A, b, x, tol, maxIter] = validarSistema(A, b, x0, tol, maxIter);
r = sorInterno(A, b, x, tol, maxIter, 1);
r.metodo = "gaussSeidel";
end
