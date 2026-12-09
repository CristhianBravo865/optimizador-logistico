function [nodos, rutas, demanda] = cargarDatos(carpeta, archivoDemanda)
%CARGARDATOS  Lee y valida nodos.csv, rutas.csv y demanda_historica.csv.
%
%   [nodos, rutas, demanda] = datos.cargarDatos(carpeta)
%   [nodos, rutas, demanda] = datos.cargarDatos(carpeta, archivoDemanda)
%
%   Entradas:
%     carpeta        : carpeta con nodos.csv y rutas.csv
%     archivoDemanda : ruta del CSV de demanda (por defecto carpeta/demanda_historica.csv)
%
%   Salidas:
%     nodos   : tabla id, nombre, tipo, oferta, x, y
%     rutas   : tabla origen, destino, distancia_km, capacidad, costo_unit
%     demanda : tabla dia, nodo, unidades (los días sin registro quedan como NaN)
%
%   Errores (identificadores):
%     datos:archivoNoEncontrado  falta alguno de los archivos
%     datos:columnasFaltantes    un CSV no tiene las columnas esperadas
%     datos:valorNoNumerico      una columna numérica tiene texto
%     datos:valorNegativo        oferta, distancia, capacidad, costo o unidades < 0
%     datos:tipoInvalido         tipo distinto de "almacen" o "venta", o faltan almacenes/tiendas
%     datos:idDuplicado          ids de nodo repetidos
%     datos:nodoDesconocido      una ruta o la demanda usa un nodo que no existe
%     datos:rutaInvalida         ruta de un nodo a sí mismo
%     datos:sinDatos             la demanda no tiene ningún registro
%
%   Complejidad: O(filas)

if nargin < 2 || isempty(archivoDemanda)
    archivoDemanda = fullfile(carpeta, 'demanda_historica.csv');
end

nodos   = leer(fullfile(carpeta, 'nodos.csv'), ["id", "nombre", "tipo", "oferta", "x", "y"], ...
               ["oferta", "x", "y"]);
rutas   = leer(fullfile(carpeta, 'rutas.csv'), ...
               ["origen", "destino", "distancia_km", "capacidad", "costo_unit"], ...
               ["distancia_km", "capacidad", "costo_unit"]);
demanda = leer(archivoDemanda, ["dia", "nodo", "unidades"], ["dia", "unidades"]);

% ---------------- Nodos
nodos.id   = string(nodos.id);
nodos.tipo = lower(strtrim(string(nodos.tipo)));
if numel(unique(nodos.id)) < height(nodos)
    error('datos:idDuplicado', 'nodos.csv tiene ids repetidos.');
end
if any(~ismember(nodos.tipo, ["almacen", "venta"]))
    error('datos:tipoInvalido', 'El tipo de nodo debe ser "almacen" o "venta".');
end
if ~any(nodos.tipo == "almacen") || ~any(nodos.tipo == "venta")
    error('datos:tipoInvalido', 'La red necesita al menos un almacén y una tienda.');
end
noNegativo(nodos.oferta, 'nodos.csv', 'oferta');

% ---------------- Rutas
rutas.origen  = string(rutas.origen);
rutas.destino = string(rutas.destino);
desconocidos = setdiff([rutas.origen; rutas.destino], nodos.id);
if ~isempty(desconocidos)
    error('datos:nodoDesconocido', 'rutas.csv usa nodos que no existen: %s.', strjoin(desconocidos, ', '));
end
if any(rutas.origen == rutas.destino)
    error('datos:rutaInvalida', 'rutas.csv tiene rutas de un nodo a sí mismo.');
end
noNegativo(rutas.distancia_km, 'rutas.csv', 'distancia_km');
noNegativo(rutas.capacidad, 'rutas.csv', 'capacidad');
noNegativo(rutas.costo_unit, 'rutas.csv', 'costo_unit');

% ---------------- Demanda
demanda.nodo = string(demanda.nodo);
if height(demanda) == 0 || all(isnan(demanda.unidades))
    error('datos:sinDatos', 'El archivo de demanda no tiene registros.');
end
desconocidos = setdiff(demanda.nodo, nodos.id(nodos.tipo == "venta"));
if ~isempty(desconocidos)
    error('datos:nodoDesconocido', 'La demanda usa nodos que no son tiendas: %s.', strjoin(desconocidos, ', '));
end
noNegativo(demanda.dia, 'demanda', 'dia');
noNegativo(demanda.unidades, 'demanda', 'unidades');
end

% =====================================================================
function T = leer(archivo, columnas, numericas)
if ~isfile(archivo)
    error('datos:archivoNoEncontrado', 'No se encontró el archivo %s.', archivo);
end
opts = detectImportOptions(archivo, 'TextType', 'string', 'Delimiter', ',');
T = readtable(archivo, opts);
[~, nombre, ext] = fileparts(archivo);
faltan = setdiff(columnas, string(T.Properties.VariableNames));
if ~isempty(faltan)
    error('datos:columnasFaltantes', '%s no tiene las columnas: %s.', [nombre ext], strjoin(faltan, ', '));
end
T = T(:, columnas);
for c = numericas
    if ~isnumeric(T.(c))
        error('datos:valorNoNumerico', 'La columna "%s" de %s debe ser numérica.', c, [nombre ext]);
    end
end
end

function noNegativo(v, archivo, columna)
if any(v < 0)
    error('datos:valorNegativo', 'La columna "%s" de %s tiene valores negativos.', columna, archivo);
end
end
