function info = generarDatos(carpeta, semilla, fraccionVacios, nDias)
%GENERARDATOS  Crea un dataset sintético reproducible de la red y de la demanda histórica.
%
%   info = generarDatos(carpeta, semilla, fraccionVacios, nDias)
%
%   Red: 2 almacenes y 8 tiendas en un plano (coordenadas en km), unidos por 17 rutas.
%   Demanda de cada tienda:  d(t) = a0 + a1*t + a2*t^2 + b1*sin(2*pi*t/7) + b2*cos(2*pi*t/7) + ruido
%   con coeficientes aleatorios. Una fracción de los días queda sin registro (celda vacía).
%
%   Archivos que escribe:
%     nodos.csv                 id, nombre, tipo (almacen|venta), oferta, x, y
%                               (oferta = capacidad de despacho del almacén en unidades/día)
%     rutas.csv                 origen, destino, distancia_km, capacidad, costo_unit
%                               (capacidad en unidades/día, costo_unit en soles por unidad y km)
%     demanda_historica.csv     dia, nodo, unidades   (con vacíos)
%     demanda_completa.csv      dia, nodo, unidades   (sin vacíos, para validar)
%     coeficientes_reales.csv   nodo, a0, a1, a2, b1, b2 (los usados para generar los datos)
%
%   Entradas:
%     carpeta        : carpeta de salida (por defecto, la carpeta de este archivo)
%     semilla        : semilla para rng (por defecto 2026)
%     fraccionVacios : fracción de días sin registro, entre 0 y 1 (por defecto 0.20)
%     nDias          : días de historia (por defecto 90)
%
%   Salidas:
%     info : struct con las tablas generadas (nodos, rutas, demanda, completa, coeficientes)

if nargin < 1 || isempty(carpeta),        carpeta = fileparts(mfilename('fullpath')); end
if nargin < 2 || isempty(semilla),        semilla = 2026; end
if nargin < 3 || isempty(fraccionVacios), fraccionVacios = 0.20; end
if nargin < 4 || isempty(nDias),          nDias = 90; end
if fraccionVacios < 0 || fraccionVacios >= 1
    error('datos:fraccionInvalida', 'fraccionVacios debe estar en [0, 1).');
end
if ~isfolder(carpeta)
    mkdir(carpeta);
end
rng(semilla);

% ---------------- Nodos
id     = ["A1"; "A2"; "T1"; "T2"; "T3"; "T4"; "T5"; "T6"; "T7"; "T8"];
nombre = ["Almacén Central"; "Almacén Norte"; "Tienda Centro"; "Tienda Mercado"; ...
          "Tienda Sur"; "Tienda Este"; "Tienda Oeste"; "Tienda Parque"; ...
          "Tienda Norte"; "Tienda Aeropuerto"];
tipo   = ["almacen"; "almacen"; repmat("venta", 8, 1)];
oferta = [1200; 800; zeros(8, 1)];
x      = [0; 12; 3; -4; 2; 9; -9; 6; 14; 20];
y      = [0; 24; 5; 7; -8; -3; 2; 12; 18; 30];
nodos = table(id, nombre, tipo, oferta, x, y);

% ---------------- Rutas (red conexa con ciclos)
pares = ["A1" "T1"; "A1" "T3"; "A1" "T5"; "A1" "T4"; "A1" "T2";
         "A2" "T7"; "A2" "T8"; "A2" "T6";
         "T1" "T2"; "T1" "T6"; "T2" "T5"; "T3" "T4"; "T4" "T6";
         "T6" "T7"; "T7" "T8"; "T1" "T4"; "T3" "T5"];
nR = size(pares, 1);
[~, io] = ismember(pares(:, 1), id);
[~, id2] = ismember(pares(:, 2), id);
distancia_km = round(hypot(x(io) - x(id2), y(io) - y(id2)) * 1.25, 1);   % 25% más que la línea recta
capacidad    = round(60 + 120 * rand(nR, 1));          % unidades por día
costo_unit   = round(0.05 + 0.10 * rand(nR, 1), 3);
rutas = table(pares(:, 1), pares(:, 2), distancia_km, capacidad, costo_unit, ...
    'VariableNames', ["origen", "destino", "distancia_km", "capacidad", "costo_unit"]);

% ---------------- Demanda histórica de cada tienda
tiendas = id(tipo == "venta");
nT = numel(tiendas);
t = (1:nDias)';
coef = [30 + 50 * rand(nT, 1), ...        % a0
        -0.1 + 0.6 * rand(nT, 1), ...     % a1
        -0.004 + 0.006 * rand(nT, 1), ... % a2
        -8 + 16 * rand(nT, 2)];           % b1, b2
dia = repmat(t, nT, 1);
nodo = repelem(tiendas, nDias);
unidades = zeros(nDias * nT, 1);
for i = 1:nT
    filas = (i - 1) * nDias + (1:nDias);
    d = numerics_matriz(t) * coef(i, :)' + 3 * randn(nDias, 1);
    unidades(filas) = max(0, round(d));
end
completa = table(dia, nodo, unidades);

historica = completa;
nVacios = round(fraccionVacios * height(historica));
historica.unidades(randperm(height(historica), nVacios)) = NaN;

coeficientes = table(tiendas, coef(:, 1), coef(:, 2), coef(:, 3), coef(:, 4), coef(:, 5), ...
    'VariableNames', ["nodo", "a0", "a1", "a2", "b1", "b2"]);

% ---------------- Escritura
writetable(nodos, fullfile(carpeta, 'nodos.csv'));
writetable(rutas, fullfile(carpeta, 'rutas.csv'));
conVacios = historica;
conVacios.unidades = string(historica.unidades);
conVacios.unidades(isnan(historica.unidades)) = "";                  % día sin registro = celda vacía
writetable(conVacios, fullfile(carpeta, 'demanda_historica.csv'));
writetable(completa, fullfile(carpeta, 'demanda_completa.csv'));
writetable(coeficientes, fullfile(carpeta, 'coeficientes_reales.csv'));

info = struct('nodos', nodos, 'rutas', rutas, 'demanda', historica, ...
    'completa', completa, 'coeficientes', coeficientes);
end

function A = numerics_matriz(t)
% Misma base que numerics.matrizDiseno(t, "cuad_estacional"), escrita aquí para que
% el generador no dependa del código que se quiere validar.
w = 2 * pi / 7;
A = [ones(size(t)), t, t.^2, sin(w * t), cos(w * t)];
end
