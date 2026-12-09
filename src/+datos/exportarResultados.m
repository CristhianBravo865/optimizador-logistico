function archivos = exportarResultados(res, carpeta, graficas, escenarios)
%EXPORTARRESULTADOS  Guarda los resultados en CSV y las gráficas en PNG.
%
%   archivos = datos.exportarResultados(res, carpeta, graficas, escenarios)
%
%   Entradas:
%     res        : struct devuelto por ejecutarPipeline
%     carpeta    : carpeta de salida (se crea si no existe)
%     graficas   : (opcional) struct cuyos campos son ejes o figuras; cada uno se
%                  guarda como <campo>.png
%     escenarios : (opcional) tabla de models.optimizarEscenarios
%
%   Salidas:
%     archivos : lista (string) de los archivos escritos
%
%   Archivos CSV: flujos.csv, volumenes.csv, iterativos.csv, almacenes.csv,
%   resumen.csv y, si se pasan, escenarios.csv
%
%   Errores:
%     datos:sinResultados   res está vacío
%
%   Complejidad: O(rutas + tiendas)

if nargin < 3 || isempty(graficas), graficas = struct(); end
if nargin < 4, escenarios = []; end
if isempty(res) || ~isstruct(res)
    error('datos:sinResultados', 'No hay resultados para exportar: primero hay que calcular la red.');
end
if ~isfolder(carpeta)
    mkdir(carpeta);
end

resumen = table(res.metodo, res.omega, res.horizonte(1), res.horizonte(2), res.costo.diario, ...
    res.costo.horizonte, max(res.flujos.saturacion), res.balanceMax, ...
    'VariableNames', ["metodo", "omega", "desde", "hasta", "costo_diario", "costo_horizonte", ...
    "saturacion_max", "balance_max"]);
tablas = {res.flujos, 'flujos.csv'; res.volumenes, 'volumenes.csv'; res.iterativos, 'iterativos.csv';
          res.almacenes, 'almacenes.csv'; resumen, 'resumen.csv'};
if ~isempty(escenarios)
    tablas(end+1, :) = {escenarios, 'escenarios.csv'};
end

archivos = strings(0, 1);
for k = 1:size(tablas, 1)
    f = string(fullfile(carpeta, tablas{k, 2}));
    writetable(tablas{k, 1}, f);
    archivos(end+1, 1) = f; %#ok<AGROW>
end
for campo = string(fieldnames(graficas))'
    h = graficas.(campo);
    if ~isempty(h) && isvalid(h)
        f = string(fullfile(carpeta, campo + ".png"));
        exportgraphics(h, f, 'Resolution', 150);
        archivos(end+1, 1) = f; %#ok<AGROW>
    end
end
end
