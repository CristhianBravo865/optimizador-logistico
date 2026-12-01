function I = simpson(f, a, b, n)
%SIMPSON  Regla de Simpson 1/3 compuesta.
%
%   I = numerics.simpson(f, a, b, n)
%
%   I = h/3 * ( f(x0) + 4*sum f(x_impares) + 2*sum f(x_pares interiores) + f(xn) ),
%   h = (b - a)/n.  Error global O(h^4).
%
%   Entradas:
%     f : function handle vectorizado
%     a, b : límites de integración
%     n : número de subintervalos (entero par >= 2)
%
%   Salidas:
%     I : aproximación de la integral
%
%   Errores:
%     numerics:nInvalido   n no es un entero positivo
%     numerics:nImpar      n es impar
%
%   Complejidad: O(n) evaluaciones de f

if ~isscalar(n) || n < 1 || n ~= fix(n)
    error('numerics:nInvalido', 'n debe ser un entero positivo.');
end
if mod(n, 2) ~= 0
    error('numerics:nImpar', 'Simpson 1/3 necesita un número par de subintervalos (n = %d).', n);
end
h = (b - a) / n;
x = a + (0:n) * h;
y = f(x);
I = h / 3 * (y(1) + y(end) + 4 * sum(y(2:2:end-1)) + 2 * sum(y(3:2:end-2)));
end
