function r = figurasPaper(carpeta)
%FIGURASPAPER  Figuras y valores del sistema iterativo y de los escenarios para el paper.
%
%   r = figurasPaper(carpeta)        (agregar antes src a la ruta)
%
%   Usa los datos de data/ (semilla 2026) y los días 91 a 97. Escribe en carpeta/figuras:
%     red_flujos.png, convergencia_iterativos.png, barrido_omega.png, escenarios.png
%   y en carpeta/resultados: iterativos.csv, barrido_omega.csv, escenarios.csv, flujos.csv
%
%   Entradas:
%     carpeta : carpeta de salida (por defecto, la de este archivo)
%
%   Salidas:
%     r : struct con res (pipeline), barrido, escenarios y recomendacion

if nargin < 1 || isempty(carpeta), carpeta = fileparts(mfilename('fullpath')); end
raiz = fileparts(fileparts(carpeta));
dirFig = fullfile(carpeta, 'figuras');  dirRes = fullfile(carpeta, 'resultados');
if ~isfolder(dirFig), mkdir(dirFig); end
if ~isfolder(dirRes), mkdir(dirRes); end
col = [37 125 224; 244 114 48; 0 184 148] / 255;
critico = [220 60 61] / 255;

[nodos, rutas, demanda] = datos.cargarDatos(fullfile(raiz, 'data'));
red = models.Red(nodos, rutas);
res = ejecutarPipeline(red, demanda, [90.5 97.5], "sor");
[L, ~] = red.laplacianaReducida();
s = red.fuentes(table(res.volumenes.nodo, res.volumenes.diario, 'VariableNames', ["nodo", "volumen"]));

% ---- Barrido de omega
omegas = (1:0.05:1.95)';
[~, its] = numerics.omegaOptimo(L, s, omegas);
rhoJ = res.iterativos.rho(1);
wTeorico = 2 / (1 + sqrt(1 - rhoJ^2));
r.barrido = table(omegas, its(:), 'VariableNames', ["omega", "iteraciones"]);

% ---- Escenarios con +40% de demanda y ampliación x2
v = table(res.volumenes.nodo, res.volumenes.diario, 'VariableNames', ["nodo", "volumen"]);
[esc, rec] = models.optimizarEscenarios(red, v, struct('crecimiento', [0 40], 'principal', 40, ...
    'ampliacion', 2, 'cierres', true));
r.res = res;  r.escenarios = esc;  r.recomendacion = rec;  r.omegaTeorico = wTeorico;

writetable(res.iterativos, fullfile(dirRes, 'iterativos.csv'));
writetable(r.barrido, fullfile(dirRes, 'barrido_omega.csv'));
writetable(esc, fullfile(dirRes, 'escenarios.csv'));
writetable(res.flujos, fullfile(dirRes, 'flujos.csv'));

% ---- Figura: red
fig = figure('Visible', 'off', 'Position', [50 50 620 560]);  theme(fig, "light");
ax = axes(fig);  hold(ax, 'on');
rampa = interp1([0 1], [204 227 253; 14 61 126] / 255, linspace(0, 1, 64));
F = res.flujos;  [io, id] = red.indicesRutas();  x = nodos.x;  y = nodos.y;
for k = 1:height(F)
    plot(ax, x([io(k) id(k)]), y([io(k) id(k)]), '-', 'Color', rampa(max(1, ceil(F.saturacion(k) * 64)), :), ...
        'LineWidth', 1 + 6 * abs(F.flujo(k)) / max(abs(F.flujo)));
    if F.saturacion(k) >= 0.6
        text(ax, mean(x([io(k) id(k)])), mean(y([io(k) id(k)])), sprintf(' %.0f%%', 100 * F.saturacion(k)), 'FontSize', 9);
    end
end
esAlm = nodos.tipo == "almacen";
plot(ax, x(esAlm), y(esAlm), 's', 'MarkerSize', 12, 'MarkerFaceColor', [0.15 0.15 0.15], 'MarkerEdgeColor', 'w');
plot(ax, x(~esAlm), y(~esAlm), 'o', 'MarkerSize', 9, 'MarkerFaceColor', 'w', 'MarkerEdgeColor', [0.15 0.15 0.15], 'LineWidth', 1.5);
text(ax, x + 0.8, y + 1.2, nodos.id, 'FontSize', 10);
colormap(ax, rampa);  clim(ax, [0 1]);  cb = colorbar(ax);
cb.Label.String = 'Saturación (flujo / capacidad)';  cb.Ticks = 0:0.25:1;  cb.TickLabels = compose("%d%%", 0:25:100);
axis(ax, 'equal');  grid(ax, 'on');  ax.YLim = [min(y) - 3, max(y) + 4];
xlabel(ax, 'x (km)');  ylabel(ax, 'y (km)');  title(ax, 'Flujo por ruta, días 91 a 97');
exportgraphics(fig, fullfile(dirFig, 'red_flujos.png'), 'Resolution', 200);  close(fig);

% ---- Figura: convergencia de los iterativos
fig = figure('Visible', 'off', 'Position', [50 50 620 420]);  theme(fig, "light");
ax = axes(fig);
nom = {'Jacobi', 'Gauss-Seidel', sprintf('SOR (\\omega = %.2f)', res.omega)};
campos = {'jacobi', 'gaussSeidel', 'sor'};
for m = 1:3
    rr = res.convergencia.(campos{m});
    semilogy(ax, 0:numel(rr) - 1, rr, 'LineWidth', 2, 'Color', col(m, :), ...
        'DisplayName', sprintf('%s: %d iteraciones', nom{m}, numel(rr) - 1));
    hold(ax, 'on');
end
grid(ax, 'on');  legend(ax, 'Location', 'northeast');
xlabel(ax, 'Iteración');  ylabel(ax, 'Residuo relativo');  title(ax, 'Convergencia en el sistema de la red');
exportgraphics(fig, fullfile(dirFig, 'convergencia_iterativos.png'), 'Resolution', 200);  close(fig);

% ---- Figura: barrido de omega
fig = figure('Visible', 'off', 'Position', [50 50 620 380]);  theme(fig, "light");
ax = axes(fig);
plot(ax, omegas, its, '-o', 'LineWidth', 2, 'Color', col(1, :), 'MarkerFaceColor', col(1, :), ...
    'DisplayName', 'Iteraciones de SOR');
hold(ax, 'on');
xline(ax, wTeorico, '--', 'Color', col(2, :), 'LineWidth', 1.5, ...
    'DisplayName', sprintf('\\omega teórico = %.3f', wTeorico));
grid(ax, 'on');  legend(ax, 'Location', 'northeast');
xlabel(ax, '\omega');  ylabel(ax, 'Iteraciones hasta residuo 10^{-10}');
title(ax, 'Iteraciones de SOR según \omega');
exportgraphics(fig, fullfile(dirFig, 'barrido_omega.png'), 'Resolution', 200);  close(fig);

% ---- Figura: escenarios
e = sortrows(esc(esc.crecimiento_pct == 40, :), 'costo_diario');
e = e(1:min(10, height(e)), :);
fig = figure('Visible', 'off', 'Position', [50 50 700 420]);  theme(fig, "light");
ax = axes(fig);
yy = (1:height(e))';
b = barh(ax, yy, e.costo_diario, 0.6, 'FaceColor', 'flat', 'EdgeColor', 'none');
b.CData = repmat(col(1, :), height(e), 1);  b.CData(~e.factible, :) = repmat(critico, sum(~e.factible), 1);
et = compose("S/ %.0f", e.costo_diario);
et(~e.factible) = et(~e.factible) + " (satura " + e.ruta_critica(~e.factible) + ")";
text(ax, e.costo_diario, yy, "  " + et, 'FontSize', 8);
ax.YTick = yy;  ax.YTickLabel = e.escenario;  ax.YDir = 'reverse';  ax.XLim = [0, 1.5 * max(e.costo_diario)];
xlabel(ax, 'Costo de transporte (S/ por día)');  grid(ax, 'on');  ax.YGrid = 'off';
title(ax, 'Escenarios con +40% de demanda (azul: sin saturación)');
exportgraphics(fig, fullfile(dirFig, 'escenarios.png'), 'Resolution', 200);  close(fig);
end
