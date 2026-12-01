function [I, T, nEval] = romberg(f, a, b, tol, maxNiv)
%ROMBERG  Integración de Romberg (extrapolación de Richardson sobre el trapecio).
%
%   [I, T, nEval] = numerics.romberg(f, a, b, tol, maxNiv)
%
%   T(k,1) = trapecio con 2^(k-1) subintervalos, reutilizando los puntos del nivel anterior
%   T(k,j) = T(k,j-1) + (T(k,j-1) - T(k-1,j-1)) / (4^(j-1) - 1)
%   Se detiene cuando |T(k,k) - T(k-1,k-1)| < tol.
%
%   Entradas:
%     f : function handle vectorizado
%     a, b : límites de integración
%     tol : tolerancia entre diagonales sucesivas (por defecto 1e-8)
%     maxNiv : número máximo de niveles (por defecto 15)
%
%   Salidas:
%     I : mejor aproximación (último elemento de la diagonal)
%     T : tabla de Romberg (triangular inferior, k x k)
%     nEval : número de evaluaciones de f usadas (2^(k-1) + 1)
%
%   Complejidad: O(2^k) evaluaciones de f para k niveles

if nargin < 4 || isempty(tol),    tol = 1e-8;  end
if nargin < 5 || isempty(maxNiv), maxNiv = 15; end
if maxNiv < 2 || maxNiv ~= fix(maxNiv)
    error('numerics:nInvalido', 'maxNiv debe ser un entero >= 2.');
end

T = zeros(maxNiv);
h = b - a;
T(1, 1) = h / 2 * (f(a) + f(b));
nEval = 2;
for k = 2:maxNiv
    h = h / 2;
    xNuevos = a + (1:2:2^(k-1)) * h;          % solo los puntos medios nuevos
    T(k, 1) = T(k-1, 1) / 2 + h * sum(f(xNuevos));
    nEval = nEval + numel(xNuevos);
    for j = 2:k
        T(k, j) = T(k, j-1) + (T(k, j-1) - T(k-1, j-1)) / (4^(j-1) - 1);
    end
    if abs(T(k, k) - T(k-1, k-1)) < tol
        T = T(1:k, 1:k);
        I = T(k, k);
        return
    end
end
I = T(maxNiv, maxNiv);
warning('numerics:rombergNoConverge', ...
    'Romberg no alcanzó la tolerancia %g en %d niveles.', tol, maxNiv);
end
