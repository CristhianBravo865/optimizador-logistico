function [w, its] = omegaOptimo(A, b, omegas, tol, maxIter)
%OMEGAOPTIMO  Barrido de omega para SOR: elige el que converge en menos iteraciones.
%
%   [w, its] = numerics.omegaOptimo(A, b, omegas, tol, maxIter)
%
%   Entradas:
%     A, b : sistema
%     omegas : valores a probar (por defecto 1:0.05:1.95)
%     tol, maxIter : como en numerics.sor
%
%   Salidas:
%     w : omega con menos iteraciones (entre los que convergen)
%     its : iteraciones para cada omega (Inf si no convergió)
%
%   Complejidad: O(numel(omegas) * costo de SOR)

if nargin < 3 || isempty(omegas), omegas = 1:0.05:1.95; end
if nargin < 4, tol = []; end
if nargin < 5, maxIter = []; end
its = inf(size(omegas));
for k = 1:numel(omegas)
    r = numerics.sor(A, b, omegas(k), [], tol, maxIter);
    if r.convergio
        its(k) = r.iter;
    end
end
if all(isinf(its))
    error('numerics:sinConvergencia', 'SOR no convergió con ninguno de los omega probados.');
end
[~, i] = min(its);
w = omegas(i);
end
