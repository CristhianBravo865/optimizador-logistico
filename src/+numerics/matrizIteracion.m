function T = matrizIteracion(A, metodo, omega)
%MATRIZITERACION  Matriz T del método iterativo x <- T*x + c para A = D + L + U.
%
%   T = numerics.matrizIteracion(A, metodo, omega)
%
%     "jacobi"       T = -D^(-1) (L + U)
%     "gaussSeidel"  T = -(D + L)^(-1) U
%     "sor"          T = (D/omega + L)^(-1) ((1/omega - 1) D - U)
%   Las inversas de matrices triangulares no se forman: cada columna de T se obtiene
%   por sustitución hacia adelante.
%
%   Entradas:
%     A : matriz n x n sin ceros en la diagonal
%     metodo : "jacobi" | "gaussSeidel" | "sor"
%     omega : factor de SOR (solo para "sor")
%
%   Salidas:
%     T : matriz de iteración n x n
%
%   Complejidad: O(n^3)

A = double(full(A));
n = size(A, 1);
D = diag(diag(A));
L = tril(A, -1);
U = triu(A, 1);
switch string(metodo)
    case "jacobi"
        T = -(L + U) ./ diag(A);
        return
    case "gaussSeidel"
        M = D + L;  N = -U;
    case "sor"
        if nargin < 3 || omega <= 0 || omega >= 2
            error('numerics:omegaInvalido', 'omega debe estar en el intervalo (0, 2).');
        end
        M = D / omega + L;  N = (1/omega - 1) * D - U;
    otherwise
        error('numerics:metodoInvalido', 'Método "%s" no válido.', string(metodo));
end
% Sustitución hacia adelante para cada columna: M * T(:,j) = N(:,j)
T = zeros(n);
for j = 1:n
    for i = 1:n
        T(i, j) = (N(i, j) - M(i, 1:i-1) * T(1:i-1, j)) / M(i, i);
    end
end
end
