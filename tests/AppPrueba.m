classdef AppPrueba < handle
%APPPRUEBA  Ventana mínima con el mismo estado que ui.App, para probar un panel por separado.
%
%   Desde la carpeta raíz del repositorio:
%     >> addpath('src', 'tests');  a = AppPrueba(pwd, @ui.panelDemanda);
%
%   Entradas:
%     raiz  : carpeta raíz del proyecto
%     panel : función del panel, panel(pestana, app)

    properties
        Raiz
        Figura
        Datos
        Red
        Resultado
        Panel       % componentes que devuelve el panel
    end

    methods
        function obj = AppPrueba(raiz, panel)
            obj.Raiz = raiz;
            obj.Figura = uifigure('Name', 'Prueba de panel', 'Position', [80 80 1100 680]);
            grupo = uitabgroup(obj.Figura, 'Units', 'normalized', 'Position', [0 0 1 1]);
            obj.Panel = panel(uitab(grupo, 'Title', 'Demanda'), obj);
        end

        function delete(obj)
            if ~isempty(obj.Figura) && isvalid(obj.Figura)
                delete(obj.Figura);
            end
        end
    end
end
