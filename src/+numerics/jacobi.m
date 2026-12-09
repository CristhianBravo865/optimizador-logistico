function r = jacobi(A, b, x0, tol, maxIter)
%JACOBI  Método iterativo de Jacobi para A*x = b.
%
%   r = numerics.jacobi(A, b, x0, tol, maxIter)
%
%   x_i^(k+1) = ( b_i - sum_{j~=i} a_ij * x_j^(k) ) / a_ii
%   Todas las componentes nuevas se calculan con los valores de la iteración anterior.
%   Converge si A es estrictamente (o irreduciblemente) diagonal dominante.
%
%   Entradas:
%     A : matriz n x n sin ceros en la diagonal
%     b : vector n x 1
%     x0 : aproximación inicial (por defecto ceros)
%     tol : tolerancia del residuo relativo ||b - A*x|| / ||b|| (por defecto 1e-10)
%     maxIter : máximo de iteraciones (por defecto 10000)
%
%   Salidas:
%     r.x : solución
%     r.iter : iteraciones usadas
%     r.residuos : residuo relativo en cada iteración (el primero es el de x0)
%     r.convergio : true si el residuo llegó a tol
%     r.metodo : "jacobi"
%
%   Errores:
%     numerics:noCuadrada, numerics:diagonalCero, numerics:parametroInvalido
%
%   Complejidad: O(n^2) por iteración

if nargin < 3, x0 = []; end
if nargin < 4, tol = []; end
if nargin < 5, maxIter = []; end
[A, b, x, tol, maxIter] = validarSistema(A, b, x0, tol, maxIter);
nb = max(norm(b), eps);
d = diag(A);
R = A - diag(d);

res = zeros(maxIter + 1, 1);
res(1) = norm(b - A*x) / nb;
k = 0;
while k < maxIter && res(k+1) > tol
    k = k + 1;
    x = (b - R*x) ./ d;
    res(k+1) = norm(b - A*x) / nb;
    if ~isfinite(res(k+1)) || res(k+1) > 1e12 * max(res(1), 1)
        break                                            % diverge
    end
end
r = resultadoIterativo("jacobi", x, k, res, tol);
end
