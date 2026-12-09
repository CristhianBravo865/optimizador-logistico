function [esc, rec] = optimizarEscenarios(red, volDiario, opciones)
%OPTIMIZARESCENARIOS  Evalúa variantes de la red y elige la de menor costo sin rutas saturadas.
%
%   [esc, rec] = models.optimizarEscenarios(red, volDiario, opciones)
%
%   Escenarios que se evalúan:
%     - la red actual con cada crecimiento de demanda pedido
%     - la red con la ruta más saturada ampliada (factor de ampliación)
%     - la red sin cada una de sus rutas (solo si sigue conexa), con el crecimiento principal
%   Cada uno se resuelve con Gauss-Seidel sobre L*p = s.
%
%   Entradas:
%     red       : objeto models.Red
%     volDiario : tabla nodo, volumen (unidades por día de cada tienda)
%     opciones  : struct con campos opcionales
%       crecimiento : crecimientos de demanda en % (por defecto [0 10 20 30 40 50])
%       principal   : crecimiento con el que se comparan ampliación y cierres (por defecto el mayor)
%       ampliacion  : factor para la capacidad de la ruta más saturada (por defecto 1.5)
%       cierres     : true para evaluar el cierre de cada ruta (por defecto true)
%       rutaAmpliar : ruta "origen-destino" a ampliar; vacío = la más saturada (por defecto)
%
%   Salidas:
%     esc : tabla escenario, tipo, crecimiento_pct, costo_diario, saturacion_max,
%           rutas_saturadas, ruta_critica, factible, iteraciones
%     rec : struct con mejor (fila de esc), rutaCritica, ahorro y texto
%
%   Complejidad: O(escenarios * iteraciones * n^2)

if nargin < 3, opciones = struct(); end
op = struct('crecimiento', [0 10 20 30 40 50], 'principal', [], 'ampliacion', 1.5, 'cierres', true, ...
    'rutaAmpliar', "");
for c = string(fieldnames(opciones))'
    op.(c) = opciones.(c);
end
if isempty(op.principal), op.principal = max(op.crecimiento); end

filas = {};

for crec = op.crecimiento
    filas(end+1, :) = evaluar(red, volDiario, sprintf('Demanda +%g%%', crec), "demanda", crec); %#ok<AGROW>
end

% Ruta más saturada con el crecimiento principal
v = volDiario;  v.volumen = v.volumen * (1 + op.principal/100);
[L, ~] = red.laplacianaReducida();
F = red.flujos(numerics.gaussSeidel(L, red.fuentes(v)).x);
[~, kCritica] = max(F.saturacion);
nombres = red.nombresRutas();
rutaCritica = nombres(kCritica);
kAmpliar = kCritica;
if strlength(string(op.rutaAmpliar)) > 0
    kAmpliar = find(nombres == string(op.rutaAmpliar), 1);
    if isempty(kAmpliar)
        error('models:rutaDesconocida', 'La ruta %s no existe.', string(op.rutaAmpliar));
    end
end
filas(end+1, :) = evaluar(red.conCapacidad(kAmpliar, op.ampliacion), volDiario, ...
    sprintf('Ampliar %s x%.2g (+%g%%)', nombres(kAmpliar), op.ampliacion, op.principal), "ampliacion", op.principal);

if op.cierres
    for k = 1:height(red.Rutas)
        r = red.sinRuta(k);
        if r.esConexa()
            filas(end+1, :) = evaluar(r, volDiario, sprintf('Cerrar %s (+%g%%)', nombres(k), op.principal), ...
                "cierre", op.principal); %#ok<AGROW>
        end
    end
end

esc = cell2table(filas, 'VariableNames', ["escenario", "tipo", "crecimiento_pct", "costo_diario", ...
    "saturacion_max", "rutas_saturadas", "ruta_critica", "factible", "iteraciones"]);

% Recomendación: el escenario factible más barato con el crecimiento principal
conPrincipal = esc(esc.crecimiento_pct == op.principal, :);
factibles = conPrincipal(conPrincipal.factible, :);
base = conPrincipal(conPrincipal.tipo == "demanda", :);
rec.rutaCritica = rutaCritica;
if isempty(factibles)
    rec.mejor = [];
    rec.ahorro = NaN;
    rec.texto = sprintf(['Con +%g%% de demanda ningún escenario evaluado evita la saturación. ' ...
        'La ruta más cargada es %s.'], op.principal, rutaCritica);
else
    [~, i] = min(factibles.costo_diario);
    rec.mejor = factibles(i, :);
    rec.ahorro = base.costo_diario - rec.mejor.costo_diario;
    if rec.ahorro >= 0, comparacion = 'menos'; else, comparacion = 'más'; end
    rec.texto = sprintf(['Con +%g%% de demanda conviene: %s. Cuesta S/ %.1f por día, S/ %.1f %s ' ...
        'que dejar la red como está, y la ruta más cargada queda al %.0f%%.'], op.principal, ...
        rec.mejor.escenario, rec.mejor.costo_diario, abs(rec.ahorro), comparacion, 100 * rec.mejor.saturacion_max);
end
end

% =====================================================================
function fila = evaluar(r, volDiario, nombre, tipo, crec)
% Resuelve la red r con la demanda aumentada en crec % y arma una fila de la tabla
v = volDiario;  v.volumen = v.volumen * (1 + crec/100);
[L, ~] = r.laplacianaReducida();
sol = numerics.gaussSeidel(L, r.fuentes(v));
F = r.flujos(sol.x);
[satMax, k] = max(F.saturacion);
etiquetas = r.nombresRutas();
fila = {string(nombre), string(tipo), crec, r.costoTotal(F), satMax, ...
        sum(F.saturacion > 1), etiquetas(k), satMax <= 1 && sol.convergio, sol.iter};
end
