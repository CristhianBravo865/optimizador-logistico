function r = analisisError(carpeta)
%ANALISISERROR  Estudio del error del ajuste de demanda y de la integración.
%
%   r = analisisError(carpeta)      (agregar antes src y data a la ruta)
%
%   Usa el dataset sintético de semilla 2026, cuyos coeficientes reales se conocen.
%   Escribe las tablas en carpeta/resultados (CSV) y las gráficas en carpeta/figuras (PNG).
%
%   Entradas:
%     carpeta : carpeta de salida (por defecto, la de este archivo)
%
%   Salidas:
%     r.suave    error de integración en 10 días, curva suave (tienda T2)
%     r.semana   error de integración en 7 días, un ciclo semanal completo (tienda T2)
%     r.esquina  error de integración en 30 días, curva que cruza el cero (tienda T1)
%     r.modelos  RMSE de cada modelo con los datos del ajuste y con días no usados
%     r.vacios   error del volumen semanal según la fracción de días sin registro
%
%   Las referencias son exactas: se usa la antiderivada del modelo en los tramos positivos.
%
%   Complejidad: dominada por 20 repeticiones del ajuste para cada fracción de vacíos

if nargin < 1 || isempty(carpeta), carpeta = fileparts(mfilename('fullpath')); end
dirRes = fullfile(carpeta, 'resultados');
dirFig = fullfile(carpeta, 'figuras');
if ~isfolder(dirRes), mkdir(dirRes); end
if ~isfolder(dirFig), mkdir(dirFig); end

tmp = tempname;
info = generarDatos(tmp, 2026, 0.20, 90);
limpiar = onCleanup(@() rmdir(tmp, 's'));
dem = models.modeloDemanda(info.demanda, "cuad_estacional");

% ---------------- Integración
r.suave   = convergencia(dem([dem.nodo] == "T2").ajuste, [90.5 100.5]);
r.semana  = convergencia(dem([dem.nodo] == "T2").ajuste, [90.5 97.5]);
r.esquina = convergencia(dem([dem.nodo] == "T1").ajuste, [90.5 120.5]);

% ---------------- Modelos: se ajusta con los días 1 a 76 y se prueba con los 14 siguientes
bases = ["lineal"; "cuadratica"; "cuad_estacional"];
rmseAjuste = zeros(3, 1);  rmsePrueba = zeros(3, 1);  r2Medio = zeros(3, 1);
for b = 1:3
    m = models.modeloDemanda(info.demanda(info.demanda.dia <= 76, :), bases(b));
    resPrueba = [];
    for i = 1:numel(m)
        p = info.completa(info.completa.nodo == m(i).nodo & info.completa.dia > 76, :);
        resPrueba = [resPrueba; p.unidades - m(i).ajuste.f(p.dia)]; %#ok<AGROW>
    end
    rmseAjuste(b) = mean(arrayfun(@(x) x.ajuste.rmse, m));
    r2Medio(b) = mean(arrayfun(@(x) x.ajuste.r2, m));
    rmsePrueba(b) = sqrt(mean(resPrueba.^2));
end
r.modelos = table(bases, rmseAjuste, r2Medio, rmsePrueba, ...
    'VariableNames', ["modelo", "rmse_ajuste", "r2_medio", "rmse_14_dias"]);

% ---------------- Días vacíos: 20 patrones al azar por fracción, volumen de 7 días
fracciones = (0:0.1:0.5)';
h = [90.5 97.5];
vReal = zeros(height(info.coeficientes), 1);
for i = 1:numel(vReal)
    vReal(i) = integralExacta(info.coeficientes{i, 2:end}', h);
end
errMedio = zeros(size(fracciones));  errMax = zeros(size(fracciones));
rng(1);
for k = 1:numel(fracciones)
    e = zeros(20, 1);
    for s = 1:20
        q = info.completa;
        q.unidades(randperm(height(q), round(fracciones(k) * height(q)))) = NaN;
        v = models.volumenDemanda(models.modeloDemanda(q), h);
        e(s) = 100 * sum(abs(v.volumen - vReal)) / sum(vReal);
    end
    errMedio(k) = mean(e);  errMax(k) = max(e);
end
r.vacios = table(100 * fracciones, errMedio, errMax, ...
    'VariableNames', ["vacios_pct", "error_medio_pct", "error_max_pct"]);

for c = ["suave", "semana", "esquina", "modelos", "vacios"]
    writetable(r.(c), fullfile(dirRes, c + ".csv"));
end
graficar(r, dirFig);
end

% =====================================================================
function T = convergencia(aj, h)
% Error absoluto con n = 10, 20, ..., 1280 subintervalos y de Romberg por nivel
f = @(t) max(aj.f(t), 0);
exacta = integralExacta(aj.coef, h);
n = 10 * 2.^(0:7)';
eT = arrayfun(@(m) abs(numerics.trapecio(f, h(1), h(2), m) - exacta), n);
eS = arrayfun(@(m) abs(numerics.simpson(f, h(1), h(2), m) - exacta), n);

previo = warning('off', 'numerics:rombergNoConverge');
restaurar = onCleanup(@() warning(previo));
[~, R] = numerics.romberg(f, h(1), h(2), 0, 12);          % tolerancia 0: todos los niveles
eR = abs(diag(R) - exacta);
nivel = (1:numel(eR))';
evR = 2.^(nivel - 1) + 1;

T = [table(repmat("trapecio", 8, 1), n + 1, eT, [NaN; log2(eT(1:7) ./ eT(2:8))], 'VariableNames', nombres());
     table(repmat("simpson", 8, 1), n + 1, eS, [NaN; log2(eS(1:7) ./ eS(2:8))], 'VariableNames', nombres());
     table(repmat("romberg", numel(eR), 1), evR, eR, nan(numel(eR), 1), 'VariableNames', nombres())];
end

function v = nombres()
v = ["metodo", "evaluaciones", "error", "orden"];
end

function I = integralExacta(c, h)
% Integral de max(d, 0) con la antiderivada de d(t) en cada tramo donde d > 0
w = 2 * pi / 7;
d = @(t) c(1) + c(2)*t + c(3)*t.^2 + c(4)*sin(w*t) + c(5)*cos(w*t);
F = @(t) c(1)*t + c(2)*t.^2/2 + c(3)*t.^3/3 - c(4)*cos(w*t)/w + c(5)*sin(w*t)/w;
t = linspace(h(1), h(2), 2001);
s = find(d(t(1:end-1)) .* d(t(2:end)) < 0);
cortes = [h(1), arrayfun(@(j) fzero(d, t([j j+1])), s), h(2)];
I = 0;
for j = 1:numel(cortes) - 1
    if d(mean(cortes([j j+1]))) > 0
        I = I + F(cortes(j+1)) - F(cortes(j));
    end
end
end

function graficar(r, dirFig)
col = [42 120 214; 235 104 52; 27 175 122] / 255;         % azul, naranja, verde
marca = {'o', 's', '^'};

fig = figure('Visible', 'off', 'Position', [50 50 1100 430]);  theme(fig, "light");
cerrar = onCleanup(@() close(fig));
tl = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact');
casos = {r.suave, 'Curva suave (T2, 10 días)'; r.esquina, 'Curva que cruza el cero (T1, 30 días)'};
metodos = ["trapecio", "simpson", "romberg"];
etiquetas = {'Trapecio', 'Simpson', 'Romberg'};
for k = 1:2
    ax = nexttile(tl);
    for m = 1:3
        q = casos{k, 1}(casos{k, 1}.metodo == metodos(m), :);
        loglog(ax, q.evaluaciones, max(q.error, 1e-14), ['-' marca{m}], 'LineWidth', 1.5, ...
            'Color', col(m, :), 'MarkerFaceColor', col(m, :), 'MarkerSize', 6, 'DisplayName', etiquetas{m});
        hold(ax, 'on');
    end
    grid(ax, 'on');  ax.MinorGridLineStyle = 'none';
    title(ax, casos{k, 2});  xlabel(ax, 'Evaluaciones de la función');  ylabel(ax, 'Error absoluto (unidades)');
    legend(ax, 'Location', 'southwest');
end
exportgraphics(fig, fullfile(dirFig, 'convergencia_integracion.png'), 'Resolution', 150);

fig2 = figure('Visible', 'off', 'Position', [50 50 700 420]);  theme(fig2, "light");
cerrar2 = onCleanup(@() close(fig2));
b = bar([r.modelos.rmse_ajuste, r.modelos.rmse_14_dias], 0.7, 'EdgeColor', 'none');
for m = 1:2
    b(m).FaceColor = col(m, :);
    text(b(m).XEndPoints, b(m).YEndPoints, compose('%.2f', b(m).YEndPoints), ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom');
end
xticklabels({'Lineal', 'Cuadrático', 'Cuadrático + ciclo semanal'});
ylabel('RMSE (unidades por día)');  xlabel('Modelo de demanda');
title('Error de cada modelo de demanda');
legend({'Días del ajuste (1 a 76)', 'Días no usados (77 a 90)'}, 'Location', 'northoutside', 'Orientation', 'horizontal');
grid on;  set(gca, 'XGrid', 'off');
exportgraphics(fig2, fullfile(dirFig, 'rmse_modelos.png'), 'Resolution', 150);

fig3 = figure('Visible', 'off', 'Position', [50 50 700 420]);  theme(fig3, "light");
cerrar3 = onCleanup(@() close(fig3));
plot(r.vacios.vacios_pct, r.vacios.error_medio_pct, '-o', 'LineWidth', 1.5, 'Color', col(1, :), ...
    'MarkerFaceColor', col(1, :), 'DisplayName', 'Promedio');
hold on;
plot(r.vacios.vacios_pct, r.vacios.error_max_pct, '--s', 'LineWidth', 1.5, 'Color', col(2, :), ...
    'MarkerFaceColor', col(2, :), 'DisplayName', 'Peor caso');
grid on;  ylim([0, 1.1 * max(r.vacios.error_max_pct)]);
xlabel('Días sin registro (%)');  ylabel('Error del volumen semanal (%)');
title('Efecto de los días vacíos (20 patrones al azar por punto)');
legend('Location', 'northwest');
exportgraphics(fig3, fullfile(dirFig, 'efecto_vacios.png'), 'Resolution', 150);
end
