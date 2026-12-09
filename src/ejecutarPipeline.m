function res = ejecutarPipeline(red, demandaTbl, horizonte, metodo, omega, base)
%EJECUTARPIPELINE  Mínimos cuadrados -> integración -> sistema iterativo.
%
%   res = ejecutarPipeline(red, demandaTbl, horizonte, metodo, omega, base)
%
%   1. models.modeloDemanda ajusta la demanda de cada tienda (mínimos cuadrados).
%   2. models.volumenDemanda la integra en el horizonte (Simpson) y se pasa a unidades
%      por día dividiendo entre la duración, para compararla con las capacidades.
%   3. La red arma L*p = s y se resuelve con el método iterativo elegido; además se
%      resuelve con los tres métodos para comparar iteraciones y radio espectral.
%
%   Entradas:
%     red        : objeto models.Red
%     demandaTbl : tabla dia, nodo, unidades
%     horizonte  : [T0 T1] en días (los días 91 a 97 son [90.5 97.5])
%     metodo     : "jacobi" | "gaussSeidel" | "sor" (por defecto "sor")
%     omega      : factor de SOR; vacío = el óptimo del barrido (numerics.omegaOptimo)
%     base       : modelo de demanda (por defecto "cuad_estacional")
%
%   Salidas:
%     res.ajustes      salida de models.modeloDemanda
%     res.volumenes    tabla nodo, volumen (horizonte), diario (por día)
%     res.solucion     struct del método elegido (x, iter, residuos, convergio, ...)
%     res.flujos       tabla de models.Red.flujos (flujo, saturación y costo por ruta)
%     res.costo        struct con diario y horizonte (soles)
%     res.almacenes    tabla id, despacho, oferta, uso (por día)
%     res.iterativos   tabla metodo, iteraciones, residuo, convergio, rho
%     res.convergencia struct con el historial de residuos de cada método
%     res.balanceMax   máximo de |neto - s| en los nodos (conservación)
%     res.tiempos      segundos de cada etapa
%     res.metodo, res.omega, res.horizonte, res.base
%
%   Errores:
%     pipeline:metodoInvalido   método desconocido
%     (y los de cada etapa: datos, numerics y models)
%
%   Complejidad: ajuste O(tiendas*m*k^2) + integración O(tiendas*n) + O(iter*n^2) por método

if nargin < 4 || isempty(metodo), metodo = "sor"; end
if nargin < 5, omega = []; end
if nargin < 6 || isempty(base), base = "cuad_estacional"; end
metodo = string(metodo);
if ~ismember(metodo, ["jacobi", "gaussSeidel", "sor"])
    error('pipeline:metodoInvalido', 'Método "%s" no válido: use jacobi, gaussSeidel o sor.', metodo);
end

% ---------------- Etapa 1: mínimos cuadrados
t0 = tic;
ajustes = models.modeloDemanda(demandaTbl, base);
tiempos.ajuste = toc(t0);

% ---------------- Etapa 2: integración
t0 = tic;
vol = models.volumenDemanda(ajustes, horizonte, "simpson");
dias = horizonte(2) - horizonte(1);
vol.diario = vol.volumen / dias;
tiempos.integracion = toc(t0);

% ---------------- Etapa 3: sistema iterativo
t0 = tic;
volDiario = table(vol.nodo, vol.diario, 'VariableNames', ["nodo", "volumen"]);
[L, ~] = red.laplacianaReducida();
[s, ~, sTotal] = red.fuentes(volDiario);
if isempty(omega)
    omega = numerics.omegaOptimo(L, s);
end
sol.jacobi = numerics.jacobi(L, s);
sol.gaussSeidel = numerics.gaussSeidel(L, s);
sol.sor = numerics.sor(L, s, omega);
tiempos.sistema = toc(t0);

elegido = sol.(metodo);
if ~elegido.convergio
    warning('pipeline:sinConvergencia', 'El método %s no llegó a la tolerancia.', metodo);
end
F = red.flujos(elegido.x);
neto = red.netoPorNodo(F);

% ---------------- Resultados
nombres = ["jacobi"; "gaussSeidel"; "sor"];
iteraciones = arrayfun(@(m) sol.(m).iter, nombres);
residuo = arrayfun(@(m) sol.(m).residuos(end), nombres);
convergio = arrayfun(@(m) sol.(m).convergio, nombres);
rho = [numerics.radioEspectral(numerics.matrizIteracion(L, "jacobi"));
       numerics.radioEspectral(numerics.matrizIteracion(L, "gaussSeidel"));
       numerics.radioEspectral(numerics.matrizIteracion(L, "sor", omega))];

esAlm = red.Nodos.tipo == "almacen";
despacho = neto(esAlm);
oferta = red.Nodos.oferta(esAlm);

res.ajustes = ajustes;
res.volumenes = vol(:, ["nodo", "volumen", "diario"]);
res.solucion = elegido;
res.flujos = F;
res.costo = struct('diario', red.costoTotal(F), 'horizonte', red.costoTotal(F) * dias);
res.almacenes = table(red.Nodos.id(esAlm), despacho, oferta, despacho ./ oferta, ...
    'VariableNames', ["id", "despacho", "oferta", "uso"]);
res.iterativos = table(nombres, iteraciones, residuo, convergio, rho, ...
    'VariableNames', ["metodo", "iteraciones", "residuo", "convergio", "rho"]);
res.convergencia = struct('jacobi', sol.jacobi.residuos, 'gaussSeidel', sol.gaussSeidel.residuos, ...
    'sor', sol.sor.residuos);
res.balanceMax = max(abs(neto - sTotal));
res.tiempos = tiempos;
res.metodo = metodo;
res.omega = omega;
res.horizonte = horizonte;
res.base = string(base);
end
