function I = trapecio(f, a, b, n)
%TRAPECIO  Regla del trapecio compuesta.
%
%   I = numerics.trapecio(f, a, b, n)
%
%   I = h * ( f(x0)/2 + f(x1) + ... + f(x_{n-1}) + f(xn)/2 ),   h = (b - a)/n
%   Error global O(h^2).
%
%   Entradas:
%     f : function handle vectorizado
%     a, b : límites de integración
%     n : número de subintervalos (entero >= 1)
%
%   Salidas:
%     I : aproximación de la integral
%
%   Errores:
%     numerics:nInvalido   n no es un entero positivo
%
%   Complejidad: O(n) evaluaciones de f

if ~isscalar(n) || n < 1 || n ~= fix(n)
    error('numerics:nInvalido', 'n debe ser un entero positivo.');
end
h = (b - a) / n;
x = a + (0:n) * h;
y = f(x);
I = h * (sum(y) - (y(1) + y(end)) / 2);
end
