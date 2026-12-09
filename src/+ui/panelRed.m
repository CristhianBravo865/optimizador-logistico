function c = panelRed(pestana, app)
%PANELRED  Pestaña de la red: flujos, saturación y convergencia de los métodos iterativos.
%
%   c = ui.panelRed(pestana, app)
%
%   Usa app.Datos (de la pestaña de demanda), arma app.Red y guarda en app.Resultado
%   la salida de ejecutarPipeline. Dibuja la red con el grosor de cada ruta según su
%   flujo y el color según su saturación, y compara la convergencia de Jacobi,
%   Gauss-Seidel y SOR.
%
%   Entradas:
%     pestana : uitab donde se dibuja
%     app     : objeto ui.App (estado compartido)
%
%   Salidas:
%     c : struct con los componentes y las acciones calcular() y dibujar()
%
%   Complejidad: la de ejecutarPipeline

fig = ancestor(pestana, 'figure');
colSerie = [37 125 224; 244 114 48; 0 184 148] / 255;       % Jacobi, Gauss-Seidel, SOR
critico = [220 60 61] / 255;                                % ruta saturada
rampa = interp1([0 1], [204 227 253; 14 61 126] / 255, linspace(0, 1, 64));   % azul claro -> oscuro

g = uigridlayout(pestana, [3 2]);
g.RowHeight = {30, '3x', '2x'};
g.ColumnWidth = {'3x', '2x'};

barra = uigridlayout(g, [1 7], 'Padding', 0);
barra.Layout.Row = 1;  barra.Layout.Column = [1 2];
barra.ColumnWidth = {50, 120, 20, 70, 110, 120, '1x'};
uilabel(barra, 'Text', 'Método');
c.metodo = uidropdown(barra, 'Items', {'SOR', 'Gauss-Seidel', 'Jacobi'}, ...
    'ItemsData', {'sor', 'gaussSeidel', 'jacobi'}, 'ValueChangedFcn', @(~, ~) calcular());
uilabel(barra, 'Text', 'ω');
c.omega = uispinner(barra, 'Value', 1.5, 'Limits', [0.05 1.95], 'Step', 0.05, ...
    'ValueDisplayFormat', '%.2f', 'Enable', 'off', 'ValueChangedFcn', @(~, ~) calcular());
c.omegaAuto = uicheckbox(barra, 'Text', 'ω automático', 'Value', true, ...
    'ValueChangedFcn', @(o, ~) cambiarAuto(o.Value));
c.btnCalcular = uibutton(barra, 'Text', 'Calcular red', 'ButtonPushedFcn', @(~, ~) calcular());
c.estado = uilabel(barra, 'Text', 'Cargue la demanda y pulse Calcular red.');

c.ejesRed = uiaxes(g);
c.ejesRed.Layout.Row = 2;  c.ejesRed.Layout.Column = 1;
c.ejesConv = uiaxes(g);
c.ejesConv.Layout.Row = 2;  c.ejesConv.Layout.Column = 2;

c.tablaFlujos = uitable(g, 'RowName', {}, 'ColumnName', ...
    {'Ruta', 'Flujo (u/día)', 'Capacidad', 'Saturación %', 'Costo (S/ por día)'});
c.tablaFlujos.Layout.Row = 3;  c.tablaFlujos.Layout.Column = 1;
c.tablaMetodos = uitable(g, 'RowName', {}, 'ColumnName', ...
    {'Método', 'Iteraciones', 'Residuo final', 'Radio espectral'});
c.tablaMetodos.Layout.Row = 3;  c.tablaMetodos.Layout.Column = 2;

c.calcular = @calcular;
c.dibujar = @dibujar;

% =====================================================================
    function cambiarAuto(auto)
        c.omega.Enable = matlab.lang.OnOffSwitchState(~auto);
        calcular();
    end

    function calcular()
        if ~isstruct(app.Datos) || ~isfield(app.Datos, 'ajustes')
            c.estado.Text = 'Primero cargue la demanda en la pestaña 1.';
            return
        end
        try
            app.Red = models.Red(app.Datos.nodos, app.Datos.rutas);
            omega = [];
            if ~c.omegaAuto.Value, omega = c.omega.Value; end
            avisoPrevio = warning('off', 'pipeline:sinConvergencia');
            restaurar = onCleanup(@() warning(avisoPrevio));
            res = ejecutarPipeline(app.Red, app.Datos.demanda, app.Datos.horizonte, ...
                string(c.metodo.Value), omega, app.Datos.base);
            app.Resultado = res;
            app.Escenarios = [];
            if c.omegaAuto.Value, c.omega.Value = res.omega; end
            dibujar();
        catch err
            app.Resultado = [];
            c.estado.Text = 'No se pudo calcular la red.';
            uialert(fig, err.message, 'No se pudo calcular la red', 'Icon', 'error');
        end
    end

    function dibujar()
        res = app.Resultado;
        if isempty(res), return, end
        red = app.Red;
        F = res.flujos;
        x = red.Nodos.x;  y = red.Nodos.y;
        [io, id] = red.indicesRutas();

        % ---- Red
        ax = c.ejesRed;
        cla(ax);  hold(ax, 'on');
        maxF = max(abs(F.flujo));
        for k = 1:height(F)
            sat = F.saturacion(k);
            if sat > 1
                color = critico;  estilo = '--';
            else
                color = rampa(max(1, ceil(sat * 64)), :);  estilo = '-';
            end
            plot(ax, x([io(k) id(k)]), y([io(k) id(k)]), estilo, 'Color', color, ...
                'LineWidth', 1 + 6 * abs(F.flujo(k)) / maxF, 'HandleVisibility', 'off');
            if sat >= 0.7
                text(ax, mean(x([io(k) id(k)])), mean(y([io(k) id(k)])), sprintf(' %.0f%%', 100 * sat), ...
                    'FontSize', 9, 'FontWeight', 'bold', 'Color', [0.1 0.1 0.1]);
            end
        end
        esAlm = red.Nodos.tipo == "almacen";
        plot(ax, x(esAlm), y(esAlm), 's', 'MarkerSize', 13, 'MarkerFaceColor', [0.15 0.15 0.15], ...
            'MarkerEdgeColor', 'w', 'LineWidth', 2, 'DisplayName', 'Almacén');
        plot(ax, x(~esAlm), y(~esAlm), 'o', 'MarkerSize', 10, 'MarkerFaceColor', [1 1 1], ...
            'MarkerEdgeColor', [0.15 0.15 0.15], 'LineWidth', 1.5, 'DisplayName', 'Tienda');
        if any(F.saturacion > 1)
            plot(ax, NaN, NaN, '--', 'Color', critico, 'LineWidth', 2, 'DisplayName', 'Ruta saturada');
        end
        text(ax, x + 0.8, y + 1.2, red.Nodos.id, 'FontSize', 10);
        hold(ax, 'off');
        colormap(ax, rampa);  clim(ax, [0 1]);
        cb = colorbar(ax);  cb.Label.String = 'Saturación (flujo / capacidad)';
        cb.Ticks = 0:0.25:1;  cb.TickLabels = compose('%d%%', 0:25:100);
        axis(ax, 'equal');  grid(ax, 'on');
        ax.YLim = [min(y) - 3, max(y) + 4];  ax.XLim = [min(x) - 4, max(x) + 6];
        xlabel(ax, 'x (km)');  ylabel(ax, 'y (km)');
        title(ax, sprintf('Flujo por ruta (grosor) y saturación (color), días %g a %g', ...
            res.horizonte(1) + 0.5, res.horizonte(2) - 0.5));
        legend(ax, 'Location', 'southeast');

        % ---- Convergencia
        ax = c.ejesConv;
        cla(ax);
        etiquetas = {'Jacobi', 'Gauss-Seidel', sprintf('SOR (ω = %.2f)', res.omega)};
        campos = {'jacobi', 'gaussSeidel', 'sor'};
        for m = 1:3
            r = res.convergencia.(campos{m});
            semilogy(ax, 0:numel(r) - 1, r, 'LineWidth', 2, 'Color', colSerie(m, :), ...
                'DisplayName', sprintf('%s: %d iteraciones', etiquetas{m}, numel(r) - 1));
            hold(ax, 'on');
        end
        hold(ax, 'off');  grid(ax, 'on');
        xlabel(ax, 'Iteración');  ylabel(ax, 'Residuo relativo ||s - Lp|| / ||s||');
        title(ax, 'Convergencia de los métodos iterativos');
        legend(ax, 'Location', 'northeast');

        % ---- Tablas y estado
        c.tablaFlujos.Data = table(red.nombresRutas(), round(F.flujo, 2), F.capacidad, ...
            round(100 * F.saturacion, 1), round(F.costo, 2));
        it = res.iterativos;
        c.tablaMetodos.Data = table(string(etiquetas(:)), it.iteraciones, it.residuo, round(it.rho, 4));
        c.estado.Text = sprintf(['Costo: S/ %.1f por día (S/ %.1f en el horizonte). Saturación máxima: %.0f%%. ' ...
            'Conservación del flujo: error %.1e.'], res.costo.diario, res.costo.horizonte, ...
            100 * max(F.saturacion), res.balanceMax);
    end
end
