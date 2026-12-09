function r = sorInterno(A, b, x, tol, maxIter, omega)
%SORINTERNO  Barrido de Gauss-Seidel con relajación omega (omega = 1 es Gauss-Seidel).
n = numel(b);
nb = max(norm(b), eps);
res = zeros(maxIter + 1, 1);
res(1) = norm(b - A*x) / nb;
k = 0;
while k < maxIter && res(k+1) > tol
    k = k + 1;
    for i = 1:n
        xgs = (b(i) - A(i, 1:i-1) * x(1:i-1) - A(i, i+1:n) * x(i+1:n)) / A(i, i);
        x(i) = (1 - omega) * x(i) + omega * xgs;
    end
    res(k+1) = norm(b - A*x) / nb;
    if ~isfinite(res(k+1)) || res(k+1) > 1e12 * max(res(1), 1)
        break                                            % diverge
    end
end
r = resultadoIterativo("sor", x, k, res, tol);
end
