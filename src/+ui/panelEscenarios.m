function c = panelEscenarios(pestana, app)
%PANELESCENARIOS  Pestaña de escenarios: sliders, comparación de costos y exportación.
%
%   c = ui.panelEscenarios(pestana, app)
%
%   Con la red y la demanda de app.Resultado evalúa escenarios con
%   models.optimizarEscenarios: crecimiento de la demanda, ampliación de una ruta y
%   cierre de cada ruta. Muestra el costo de cada uno, marca los que saturan alguna
%   ruta y da una recomendación. También exporta los resultados (CSV y PNG).
%
%   Entradas:
%     pestana : uitab donde se dibuja
%     app     : objeto ui.App (estado compartido)
%
%   Salidas:
%     c : struct con los componentes y las acciones evaluar(), refrescar() y exportar(carpeta)
%
%   Complejidad: la de models.optimizarEscenarios

fig = ancestor(pestana, 'figure');
colOk = [37 125 224] / 255;
critico = [220 60 61] / 255;

g = uigridlayout(pestana, [4 2]);
g.RowHeight = {34, 34, '1x', 110};
g.ColumnWidth = {'3x', '2x'};

f1 = uigridlayout(g, [1 6], 'Padding', 0);
f1.Layout.Row = 1;  f1.Layout.Column = [1 2];
f1.ColumnWidth = {170, 250, 60, 160, 250, 60};
uilabel(f1, 'Text', 'Crecimiento de la demanda');
c.crecimiento = uislider(f1, 'Limits', [0 100], 'Value', 40, 'MajorTicks', 0:20:100, ...
    'ValueChangedFcn', @(~, ~) actualizarEtiquetas());
c.txtCrecimiento = uilabel(f1, 'Text', '40%');
uilabel(f1, 'Text', 'Ampliar la capacidad x');
c.factor = uislider(f1, 'Limits', [1 3], 'Value', 2, 'MajorTicks', 1:0.5:3, ...
    'ValueChangedFcn', @(~, ~) actualizarEtiquetas());
c.txtFactor = uilabel(f1, 'Text', '2.0');

f2 = uigridlayout(g, [1 6], 'Padding', 0);
f2.Layout.Row = 2;  f2.Layout.Column = [1 2];
f2.ColumnWidth = {100, 200, 170, 150, 170, '1x'};
uilabel(f2, 'Text', 'Ruta a ampliar');
c.ruta = uidropdown(f2, 'Items', {'La más saturada'}, 'ItemsData', {''});
c.cierres = uicheckbox(f2, 'Text', 'Probar cierre de cada ruta', 'Value', true);
c.btnEvaluar = uibutton(f2, 'Text', 'Evaluar escenarios', 'ButtonPushedFcn', @(~, ~) evaluar());
c.btnExportar = uibutton(f2, 'Text', 'Exportar resultados', 'ButtonPushedFcn', @(~, ~) elegirCarpeta());
c.estado = uilabel(f2, 'Text', '');

c.ejes = uiaxes(g);
c.ejes.Layout.Row = 3;  c.ejes.Layout.Column = 1;
c.tabla = uitable(g, 'RowName', {}, 'ColumnName', ...
    {'Escenario', 'Costo (S/ por día)', 'Saturación máx. %', 'Rutas saturadas', 'Sin saturación'});
c.tabla.Layout.Row = 3;  c.tabla.Layout.Column = 2;

c.recomendacion = uitextarea(g, 'Editable', 'off', 'FontSize', 14, ...
    'Value', 'Calcule la red y pulse Evaluar escenarios.');
c.recomendacion.Layout.Row = 4;  c.recomendacion.Layout.Column = [1 2];

c.evaluar = @evaluar;
c.refrescar = @refrescar;
c.exportar = @exportar;

% =====================================================================
    function actualizarEtiquetas()
        c.crecimiento.Value = round(c.crecimiento.Value / 5) * 5;
        c.factor.Value = round(c.factor.Value * 10) / 10;
        c.txtCrecimiento.Text = sprintf('%g%%', c.crecimiento.Value);
        c.txtFactor.Text = sprintf('%.1f', c.factor.Value);
    end

    function refrescar()
        if isempty(app.Red), return, end
        nombres = cellstr(app.Red.nombresRutas());
        c.ruta.Items = [{'La más saturada'}, nombres(:)'];
        c.ruta.ItemsData = [{''}, nombres(:)'];
    end

    function evaluar()
        if isempty(app.Resultado)
            uialert(fig, 'Primero calcule la red en la pestaña 2.', 'Faltan datos', 'Icon', 'warning');
            return
        end
        try
            actualizarEtiquetas();
            v = table(app.Resultado.volumenes.nodo, app.Resultado.volumenes.diario, ...
                'VariableNames', ["nodo", "volumen"]);
            crec = c.crecimiento.Value;
            op = struct('crecimiento', unique([0 crec]), 'principal', crec, ...
                'ampliacion', c.factor.Value, 'cierres', c.cierres.Value, 'rutaAmpliar', string(c.ruta.Value));
            [esc, rec] = models.optimizarEscenarios(app.Red, v, op);
            app.Escenarios = esc;
            dibujar(esc, rec, crec);
        catch err
            uialert(fig, err.message, 'No se pudieron evaluar los escenarios', 'Icon', 'error');
        end
    end

    function dibujar(esc, rec, crec)
        % Barras: escenarios con el crecimiento elegido, ordenados por costo
        e = esc(esc.crecimiento_pct == crec, :);
        e = sortrows(e, 'costo_diario');
        mostrar = min(height(e), 12);
        e = e(1:mostrar, :);
        ax = c.ejes;
        cla(ax);
        y = (1:height(e))';
        b = barh(ax, y, e.costo_diario, 0.6, 'FaceColor', 'flat', 'EdgeColor', 'none');
        b.CData = repmat(colOk, height(e), 1);
        b.CData(~e.factible, :) = repmat(critico, sum(~e.factible), 1);
        etiqueta = compose("S/ %.0f", e.costo_diario);
        etiqueta(~e.factible) = etiqueta(~e.factible) + "  (satura " + e.ruta_critica(~e.factible) + ")";
        text(ax, e.costo_diario, y, "  " + etiqueta, 'FontSize', 9, 'VerticalAlignment', 'middle');
        ax.YTick = y;  ax.YTickLabel = e.escenario;  ax.YDir = 'reverse';  ax.YLim = [0.4, height(e) + 0.6];
        ax.XLim = [0, 1.45 * max(e.costo_diario)];
        xlabel(ax, 'Costo de transporte (S/ por día)');
        title(ax, sprintf('Escenarios con +%g%% de demanda (azul: sin saturación, rojo: con saturación)', crec));
        grid(ax, 'on');  ax.YGrid = 'off';

        c.tabla.Data = table(esc.escenario, round(esc.costo_diario, 1), round(100 * esc.saturacion_max, 1), ...
            esc.rutas_saturadas, esc.factible);
        c.recomendacion.Value = {rec.texto; sprintf('Ruta más cargada: %s.', rec.rutaCritica)};
        c.estado.Text = sprintf('%d escenarios evaluados.', height(esc));
    end

    function elegirCarpeta()
        carpeta = uigetdir(app.Raiz, 'Carpeta donde guardar los resultados');
        figure(fig);
        if isequal(carpeta, 0), return, end
        exportar(carpeta);
    end

    function archivos = exportar(carpeta)
        archivos = strings(0, 1);
        try
            graficas = struct('red', app.Paneles.red.ejesRed, 'convergencia', app.Paneles.red.ejesConv, ...
                'demanda', app.Paneles.demanda.ejes);
            if ~isempty(app.Escenarios), graficas.escenarios = c.ejes; end
            archivos = datos.exportarResultados(app.Resultado, carpeta, graficas, app.Escenarios);
            c.estado.Text = sprintf('Se guardaron %d archivos en %s.', numel(archivos), carpeta);
        catch err
            uialert(fig, err.message, 'No se pudo exportar', 'Icon', 'error');
        end
    end
end
