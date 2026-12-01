function [x, L] = cholesky(M, b)
%CHOLESKY  Resuelve M*x = b con M simétrica definida positiva (M = L*L').
%
%   [x, L] = numerics.cholesky(M, b)
%
%   1. Factorización de Cholesky:  L(j,j) = sqrt(M(j,j) - sum_k L(j,k)^2)
%                                  L(i,j) = (M(i,j) - sum_k L(i,k)*L(j,k)) / L(j,j),  i > j
%   2. Sustitución hacia adelante:  L*z  = b
%   3. Sustitución hacia atrás:     L'*x = z
%
%   Entradas:
%     M : matriz k x k simétrica definida positiva
%     b : vector k x 1 (o matriz k x p: se resuelven p sistemas)
%
%   Salidas:
%     x : solución k x 1 (o k x p)
%     L : factor triangular inferior
%
%   Errores:
%     numerics:noCuadrada         M no es cuadrada o b no tiene k filas
%     numerics:noSimetrica        M no es simétrica
%     numerics:noDefinidaPositiva aparece un pivote <= 0
%
%   Complejidad: O(k^3/3) la factorización y O(k^2) cada sustitución

[k, kc] = size(M);
if k ~= kc || size(b, 1) ~= k
    error('numerics:noCuadrada', 'M debe ser cuadrada y b debe tener %d filas.', k);
end
escala = max(1, max(abs(M(:))));
if max(abs(M - M'), [], 'all') > 1e-10 * escala
    error('numerics:noSimetrica', 'La matriz no es simétrica.');
end

% --- Factorización
L = zeros(k);
for j = 1:k
    s = M(j, j) - sum(L(j, 1:j-1).^2);
    if s <= 0
        error('numerics:noDefinidaPositiva', ...
            'La matriz no es definida positiva (pivote %d = %g).', j, s);
    end
    L(j, j) = sqrt(s);
    for i = j+1:k
        L(i, j) = (M(i, j) - sum(L(i, 1:j-1) .* L(j, 1:j-1))) / L(j, j);
    end
end

% --- Sustitución hacia adelante: L*z = b
p = size(b, 2);
z = zeros(k, p);
for i = 1:k
    z(i, :) = (b(i, :) - L(i, 1:i-1) * z(1:i-1, :)) / L(i, i);
end

% --- Sustitución hacia atrás: L'*x = z
x = zeros(k, p);
for i = k:-1:1
    x(i, :) = (z(i, :) - L(i+1:k, i)' * x(i+1:k, :)) / L(i, i);
end
end
