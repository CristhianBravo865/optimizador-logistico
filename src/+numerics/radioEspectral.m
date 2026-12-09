function rho = radioEspectral(T, maxIter, tol)
%RADIOESPECTRAL  Estima el radio espectral de la matriz de iteración T (método de la potencia).
%
%   rho = numerics.radioEspectral(T, maxIter, tol)
%
%   Repite v <- T*T*v / ||T*T*v|| y estima rho = sqrt(||T*T*v||). Se usan dos pasos
%   por vuelta para que funcione también cuando el valor propio dominante es negativo
%   o es un par complejo. Un método iterativo x <- T*x + c converge si rho(T) < 1, y
%   el error baja aproximadamente rho veces en cada iteración.
%
%   Entradas:
%     T : matriz de iteración n x n (ver numerics.matrizIteracion)
%     maxIter : máximo de iteraciones (por defecto 5000)
%     tol : cambio relativo para detenerse (por defecto 1e-12)
%
%   Salidas:
%     rho : estimación de max |lambda(T)|
%
%   Complejidad: O(n^2) por iteración

if nargin < 2 || isempty(maxIter), maxIter = 5000; end
if nargin < 3 || isempty(tol), tol = 1e-12; end
n = size(T, 1);
v = ones(n, 1) + (1:n)' / n;            % vector inicial fijo con componentes distintas
v = v / norm(v);
rho = 0;
for k = 1:maxIter
    w = T * (T * v);
    nw = norm(w);
    if nw == 0
        rho = 0;
        return
    end
    nuevo = sqrt(nw);
    v = w / nw;
    if abs(nuevo - rho) <= tol * max(1, nuevo)
        rho = nuevo;
        return
    end
    rho = nuevo;
end
end
