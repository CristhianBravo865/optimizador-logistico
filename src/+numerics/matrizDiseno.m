function A = matrizDiseno(t, base)
%MATRIZDISENO  Matriz de diseño para el ajuste de demanda por mínimos cuadrados.
%
%   A = numerics.matrizDiseno(t, base)
%
%   Cada fila corresponde a un día t y cada columna a un término del modelo:
%     "lineal"          d(t) = a0 + a1*t
%     "cuadratica"      d(t) = a0 + a1*t + a2*t^2
%     "cuad_estacional" d(t) = a0 + a1*t + a2*t^2 + b1*sin(2*pi*t/7) + b2*cos(2*pi*t/7)
%   El término estacional modela el ciclo semanal de la demanda.
%
%   Entradas:
%     t    : vector de tiempos (días); se usa como columna
%     base : "lineal" | "cuadratica" | "cuad_estacional"
%
%   Salidas:
%     A    : matriz m x k (una columna por término del modelo)
%
%   Complejidad: O(m*k)

t = double(t(:));
switch string(base)
    case "lineal"
        A = [ones(size(t)), t];
    case "cuadratica"
        A = [ones(size(t)), t, t.^2];
    case "cuad_estacional"
        w = 2*pi/7;
        A = [ones(size(t)), t, t.^2, sin(w*t), cos(w*t)];
    otherwise
        error('numerics:baseInvalida', ...
            'Base "%s" no válida. Use "lineal", "cuadratica" o "cuad_estacional".', string(base));
end
end
