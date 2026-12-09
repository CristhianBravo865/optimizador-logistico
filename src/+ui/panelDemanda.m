function c = panelDemanda(pestana, app)
%PANELDEMANDA  Pestaña de datos y demanda: carga de CSV, ajuste y volumen integrado.
%
%   ui.panelDemanda(pestana, app)
%   c = ui.panelDemanda(pestana, app)
%
%   Lee y escribe el estado compartido de app:
%     app.Datos     struct con nodos, rutas, demanda, base, horizonte, ajustes y volumenes
%     app.Red       se vacía cuando cambian los datos
%     app.Resultado se vacía cuando cambian los datos, el modelo o el horizonte
%
%   Entradas:
%     pestana : uitab (o contenedor de una uifigure) donde se dibuja
%     app     : objeto handle con las propiedades Raiz, Datos, Red y Resultado (ui.App)
%
%   Salidas:
%     c : struct con los componentes y las acciones cargar(carpeta, archivo) y actualizar(),
%         útil para las pruebas
%
%   Complejidad: la del ajuste y la integración de todas las tiendas en cada actualización

fig = ancestor(pestana, 'figure');

% ---------------- Distribución
g = uigridlayout(pestana, [4 2]);
g.RowHeight = {30, 30, '3x', '2x'};
g.ColumnWidth = {'3x', '2x'};

barra = uigridlayout(g, [1 3], 'Padding', 0);
barra.Layout.Row = 1;  barra.Layout.Column = [1 2];
barra.ColumnWidth = {150, 170, '1x'};
c.btnCargar = uibutton(barra, 'Text', 'Cargar demanda (CSV)', 'ButtonPushedFcn', @(~, ~) elegirArchivo());
c.btnEjemplo = uibutton(barra, 'Text', 'Usar datos de ejemplo', ...
    'ButtonPushedFcn', @(~, ~) cargar(fullfile(app.Raiz, 'data'), ''));
c.estado = uilabel(barra, 'Text', 'Sin datos cargados.');

opciones = uigridlayout(g, [1 8], 'Padding', 0);
opciones.Layout.Row = 2;  opciones.Layout.Column = [1 2];
opciones.ColumnWidth = {45, 110, 50, 190, 75, 70, 100, 70};
uilabel(opciones, 'Text', 'Tienda');
c.tienda = uidropdown(opciones, 'Items', {'-'}, 'ValueChangedFcn', @(~, ~) dibujar());
uilabel(opciones, 'Text', 'Modelo');
c.base = uidropdown(opciones, ...
    'Items', {'Tendencia + ciclo semanal', 'Cuadrático', 'Lineal'}, ...
    'ItemsData', {'cuad_estacional', 'cuadratica', 'lineal'}, ...
    'ValueChangedFcn', @(~, ~) actualizar());
uilabel(opciones, 'Text', 'Desde el día');
c.desde = uispinner(opciones, 'Value', 91, 'Limits', [1 Inf], 'RoundFractionalValues', 'on', ...
    'ValueChangedFcn', @(~, ~) actualizar());
uilabel(opciones, 'Text', 'Número de días');
c.dias = uispinner(opciones, 'Value', 7, 'Limits', [1 365], 'RoundFractionalValues', 'on', ...
    'ValueChangedFcn', @(~, ~) actualizar());

c.ejes = uiaxes(g);
c.ejes.Layout.Row = 3;  c.ejes.Layout.Column = 1;
title(c.ejes, 'Demanda');  xlabel(c.ejes, 'Día');  ylabel(c.ejes, 'Unidades por día');
grid(c.ejes, 'on');

c.tablaDatos = uitable(g, 'ColumnName', {'Día', 'Tienda', 'Unidades'}, 'RowName', {});
c.tablaDatos.Layout.Row = 3;  c.tablaDatos.Layout.Column = 2;

c.tablaVolumen = uitable(g, 'RowName', {}, 'ColumnName', ...
    {'Tienda', 'Registros', 'Faltantes', 'RMSE', 'R2', 'Trapecio', 'Simpson', 'Romberg'});
c.tablaVolumen.Layout.Row = 4;  c.tablaVolumen.Layout.Column = [1 2];

c.cargar = @cargar;
c.actualizar = @actualizar;

if isstruct(app.Datos) && isfield(app.Datos, 'demanda')
    mostrarDatos();
end

% =====================================================================
    function elegirArchivo()
        [archivo, carpeta] = uigetfile('*.csv', 'Elegir el CSV de demanda');
        figure(fig);                         % uigetfile deja la ventana atrás
        if isequal(archivo, 0)
            return
        end
        % nodos.csv y rutas.csv se buscan junto al archivo; si no están, se usan los de data/
        origen = carpeta;
        if ~isfile(fullfile(carpeta, 'nodos.csv')) || ~isfile(fullfile(carpeta, 'rutas.csv'))
            origen = fullfile(app.Raiz, 'data');
        end
        cargar(origen, fullfile(carpeta, archivo));
    end

    function cargar(carpeta, archivo)
        try
            [nodos, rutas, demanda] = datos.cargarDatos(carpeta, archivo);
        catch err
            avisar(err, 'No se pudo cargar el archivo');   % los datos anteriores no se tocan
            return
        end
        anterior = {app.Datos, app.Red, app.Resultado};
        try
            app.Datos = struct('nodos', nodos, 'rutas', rutas, 'demanda', demanda);
            app.Red = [];
            app.Resultado = [];
            mostrarDatos();
        catch err
            [app.Datos, app.Red, app.Resultado] = anterior{:};   % conserva lo que ya funcionaba
            if isstruct(app.Datos) && isfield(app.Datos, 'demanda')
                mostrarDatos();
            end
            app.Resultado = anterior{3};
            avisar(err, 'No se pudo ajustar la demanda');
        end
    end

    function mostrarDatos()
        d = app.Datos.demanda;
        c.tablaDatos.Data = table(d.dia, d.nodo, d.unidades);
        c.tienda.Items = cellstr(unique(d.nodo, 'stable'));
        c.desde.Value = max(d.dia) + 1;
        calcular();
    end

    function actualizar()
        if ~isstruct(app.Datos) || ~isfield(app.Datos, 'demanda')
            return
        end
        try
            calcular();
        catch err
            avisar(err, 'No se pudo calcular');
        end
    end

    function calcular()
        base = string(c.base.Value);
        % El día t ocupa [t-0.5, t+0.5]: N días enteros dan un intervalo de longitud N
        horizonte = c.desde.Value - 0.5 + [0, c.dias.Value];
        ajustes = models.modeloDemanda(app.Datos.demanda, base);

        vT = models.volumenDemanda(ajustes, horizonte, "trapecio");
        vS = models.volumenDemanda(ajustes, horizonte, "simpson");
        previo = warning('off', 'numerics:rombergNoConverge');
        restaurar = onCleanup(@() warning(previo));
        lastwarn('');
        vR = models.volumenDemanda(ajustes, horizonte, "romberg", 1e-6);
        [~, idAviso] = lastwarn;

        app.Datos.base = base;
        app.Datos.horizonte = horizonte;
        app.Datos.ajustes = ajustes;
        app.Datos.volumenes = vS;
        app.Resultado = [];

        rmse = arrayfun(@(x) x.ajuste.rmse, ajustes(:));
        r2 = arrayfun(@(x) x.ajuste.r2, ajustes(:));
        c.tablaVolumen.Data = table(vS.nodo, [ajustes.nDatos]', [ajustes.nFaltantes]', ...
            round(rmse, 3), round(r2, 3), round(vT.volumen, 4), round(vS.volumen, 4), round(vR.volumen, 4));

        texto = sprintf('%d registros, %d vacíos. Volumen total de %d días: %.1f unidades.', ...
            height(app.Datos.demanda), sum(isnan(app.Datos.demanda.unidades)), ...
            c.dias.Value, sum(vS.volumen));
        if strcmp(idAviso, 'numerics:rombergNoConverge')
            texto = [texto ' Romberg no llegó a la tolerancia en alguna tienda.'];
        end
        c.estado.Text = texto;
        dibujar();
    end

    function dibujar()
        if ~isstruct(app.Datos) || ~isfield(app.Datos, 'ajustes')
            return
        end
        tienda = string(c.tienda.Value);
        d = app.Datos.demanda(app.Datos.demanda.nodo == tienda, :);
        aj = app.Datos.ajustes([app.Datos.ajustes.nodo] == tienda).ajuste;
        h = app.Datos.horizonte;
        t = linspace(min(d.dia), max(max(d.dia), h(2)), 800);
        th = linspace(h(1), h(2), 300);

        cla(c.ejes);
        hold(c.ejes, 'on');
        fill(c.ejes, [th(1), th, th(end)], [0, max(aj.f(th), 0), 0], [0.95 0.75 0.45], 'FaceAlpha', 0.6, ...
            'EdgeColor', 'none', 'DisplayName', 'Volumen integrado');
        plot(c.ejes, d.dia, d.unidades, 'o', 'MarkerSize', 4, 'Color', [0.3 0.6 0.95], ...
            'DisplayName', 'Registros');
        plot(c.ejes, t, aj.f(t), '-', 'LineWidth', 1.5, 'Color', [0.8 0.2 0.2], ...
            'DisplayName', 'Curva ajustada');
        hold(c.ejes, 'off');
        title(c.ejes, sprintf('Demanda de %s (RMSE = %.2f, R2 = %.3f)', tienda, aj.rmse, aj.r2));
        legend(c.ejes, 'Location', 'best');
    end

    function avisar(err, titulo)
        c.estado.Text = [titulo '.'];
        uialert(fig, err.message, titulo, 'Icon', 'error');
    end
end
