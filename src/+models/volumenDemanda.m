function vol = volumenDemanda(dem, horizonte, metodo, n)
%VOLUMENDEMANDA  Volumen a mover en el horizonte: D_i = integral de d_i(t) en [T0, T1] (etapa 2).
%
%   vol = models.volumenDemanda(dem, horizonte, metodo, n)
%
%   Integra la curva ajustada de cada tienda con el método elegido. Si la curva
%   toma valores negativos dentro del horizonte se integra max(d(t), 0), porque
%   no existe demanda negativa.
%
%   Entradas:
%     dem       : salida de models.modeloDemanda
%     horizonte : [T0 T1] en días; dura T1 - T0 días. Cada día t ocupa [t-0.5, t+0.5],
%                 así que los días 91 a 97 (7 días) son [90.5 97.5]
%     metodo    : "simpson" (por defecto) | "trapecio" | "romberg"
%     n         : subintervalos para trapecio/Simpson (por defecto 10 por día, par);
%                 para Romberg es la tolerancia (por defecto 1e-8)
%
%   Salidas:
%     vol : tabla nodo, volumen (unidades en todo el horizonte) y metodo;
%           para comparar con capacidades por día se divide entre T1 - T0
%
%   Errores:
%     models:horizonteInvalido   horizonte no es [T0 T1] con T1 > T0
%     models:metodoInvalido      método desconocido
%
%   Complejidad: O(tiendas * n) evaluaciones del modelo

if numel(horizonte) ~= 2 || horizonte(2) <= horizonte(1)
    error('models:horizonteInvalido', 'El horizonte debe ser [T0 T1] con T1 > T0.');
end
if nargin < 3 || isempty(metodo), metodo = "simpson"; end
metodo = string(metodo);
a = horizonte(1);  b = horizonte(2);
if nargin < 4 || isempty(n)
    if metodo == "romberg"
        n = 1e-8;
    else
        n = 2 * ceil(5 * (b - a));
    end
end

nodo = strings(numel(dem), 1);
volumen = zeros(numel(dem), 1);
for i = 1:numel(dem)
    f = @(t) max(dem(i).ajuste.f(t), 0);
    switch metodo
        case "simpson"
            volumen(i) = numerics.simpson(f, a, b, n);
        case "trapecio"
            volumen(i) = numerics.trapecio(f, a, b, n);
        case "romberg"
            volumen(i) = numerics.romberg(f, a, b, n);
        otherwise
            error('models:metodoInvalido', 'Método "%s" no válido: use simpson, trapecio o romberg.', metodo);
    end
    nodo(i) = dem(i).nodo;
end
vol = table(nodo, volumen, repmat(metodo, numel(dem), 1), 'VariableNames', ["nodo", "volumen", "metodo"]);
end
