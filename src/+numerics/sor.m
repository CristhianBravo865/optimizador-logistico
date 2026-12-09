function r = sor(A, b, omega, x0, tol, maxIter)
%SOR  Sobrerrelajación sucesiva para A*x = b.
%
%   r = numerics.sor(A, b, omega, x0, tol, maxIter)
%
%   x_i^(k+1) = (1 - omega) * x_i^(k) + omega * x_i^(GS)
%   donde x_i^(GS) es el valor que daría Gauss-Seidel. Con omega = 1 es Gauss-Seidel;
%   con 1 < omega < 2 se acelera la convergencia. Para A simétrica definida positiva
%   converge con cualquier omega en (0, 2).
%
%   Entradas:
%     A : matriz n x n sin ceros en la diagonal
%     b : vector n x 1
%     omega : factor de relajación en (0, 2)
%     x0, tol, maxIter : como en numerics.jacobi
%
%   Salidas:
%     r : struct con los mismos campos que numerics.jacobi; además r.omega
%
%   Errores:
%     numerics:omegaInvalido  omega fuera de (0, 2)
%     numerics:noCuadrada, numerics:diagonalCero, numerics:parametroInvalido
%
%   Complejidad: O(n^2) por iteración

if nargin < 4, x0 = []; end
if nargin < 5, tol = []; end
if nargin < 6, maxIter = []; end
if ~isscalar(omega) || omega <= 0 || omega >= 2
    error('numerics:omegaInvalido', 'omega debe estar en el intervalo (0, 2).');
end
[A, b, x, tol, maxIter] = validarSistema(A, b, x0, tol, maxIter);
r = sorInterno(A, b, x, tol, maxIter, omega);
r.omega = omega;
end
