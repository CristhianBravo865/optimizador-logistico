function r = resultadoIterativo(metodo, x, k, res, tol)
%RESULTADOITERATIVO  Arma el struct de salida común de jacobi, gaussSeidel y sor.
r.x = x;
r.iter = k;
r.residuos = res(1:k+1);
r.convergio = res(k+1) <= tol;
r.metodo = string(metodo);
end
