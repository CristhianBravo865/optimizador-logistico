classdef App < handle
%APP  Ventana principal del Optimizador Logístico de Red (uifigure con pestañas).
%
%   app = ui.App(raiz)
%
%   Pestañas: 1. Demanda (ui.panelDemanda), 2. Red (ui.panelRed) y 3. Escenarios
%   (ui.panelEscenarios). Guarda el estado compartido entre pestañas. Al abrirse carga
%   los datos de ejemplo de data/ para que la aplicación se pueda usar de inmediato.
%
%   Entradas:
%     raiz : carpeta raíz del proyecto (por defecto, la que contiene src/)

    properties
        Raiz        % carpeta raíz del proyecto
        Figura      % uifigure
        Pestanas    % uitabgroup
        Datos       % struct con nodos, rutas, demanda, base, horizonte, ajustes y volumenes
        Red         % objeto models.Red
        Resultado   % struct devuelto por ejecutarPipeline
        Escenarios  % tabla de models.optimizarEscenarios
        Paneles     % componentes de cada pestaña
    end

    methods
        function obj = App(raiz)
            if nargin < 1 || isempty(raiz)
                raiz = fileparts(fileparts(fileparts(mfilename('fullpath'))));
            end
            obj.Raiz = raiz;
            obj.Figura = uifigure('Name', 'Optimizador Logístico de Red', 'Position', [40 40 1280 760]);
            theme(obj.Figura, "light");
            obj.Pestanas = uitabgroup(obj.Figura, 'Units', 'normalized', 'Position', [0 0 1 1]);
            tDem = uitab(obj.Pestanas, 'Title', '1. Demanda');
            tRed = uitab(obj.Pestanas, 'Title', '2. Red');
            tEsc = uitab(obj.Pestanas, 'Title', '3. Escenarios');
            obj.Paneles.demanda = ui.panelDemanda(tDem, obj);
            obj.Paneles.red = ui.panelRed(tRed, obj);
            obj.Paneles.escenarios = ui.panelEscenarios(tEsc, obj);
            obj.Pestanas.SelectionChangedFcn = @(~, e) obj.alCambiarPestana(e.NewValue);
            obj.Paneles.demanda.cargar(fullfile(raiz, 'data'), '');
        end

        function alCambiarPestana(obj, pestana)
            %ALCAMBIARPESTANA  Recalcula la red si los datos cambiaron desde el último cálculo.
            if startsWith(pestana.Title, "2") || startsWith(pestana.Title, "3")
                if isempty(obj.Resultado) && isstruct(obj.Datos) && isfield(obj.Datos, 'ajustes')
                    obj.Paneles.red.calcular();
                end
            end
            if startsWith(pestana.Title, "3")
                obj.Paneles.escenarios.refrescar();
            end
        end

        function delete(obj)
            if ~isempty(obj.Figura) && isvalid(obj.Figura)
                delete(obj.Figura);
            end
        end
    end
end
