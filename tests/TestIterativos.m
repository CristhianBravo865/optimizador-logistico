classdef TestIterativos < matlab.unittest.TestCase
%TESTITERATIVOS  Pruebas de numerics.jacobi, numerics.gaussSeidel, numerics.sor,
%   numerics.omegaOptimo, numerics.radioEspectral y numerics.matrizIteracion.

    properties
        A     % matriz simétrica, diagonal dominante (laplaciana de una malla con un nodo fijo)
        b
    end

    methods (TestClassSetup)
        function agregarRuta(tc)
            raiz = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(raiz, 'src')));
            n = 12;
            T = 2*eye(n) - diag(ones(n-1, 1), 1) - diag(ones(n-1, 1), -1);
            T(1, 1) = 3;                                   % nodo unido a la referencia
            tc.A = T;
            tc.b = (1:n)';
        end
    end

    methods (Test)
        function igualAlOperadorBackslash(tc)
            ref = tc.A \ tc.b;
            rJ = numerics.jacobi(tc.A, tc.b);
            rG = numerics.gaussSeidel(tc.A, tc.b);
            rS = numerics.sor(tc.A, tc.b, 1.5);
            tc.verifyTrue(rJ.convergio && rG.convergio && rS.convergio);
            tc.verifyEqual(rJ.x, ref, 'RelTol', 1e-8);
            tc.verifyEqual(rG.x, ref, 'RelTol', 1e-8);
            tc.verifyEqual(rS.x, ref, 'RelTol', 1e-8);
            tc.verifyLessThanOrEqual(rS.residuos(end), 1e-10);
        end

        function gaussSeidelMenosIteracionesQueJacobi(tc)
            rJ = numerics.jacobi(tc.A, tc.b);
            rG = numerics.gaussSeidel(tc.A, tc.b);
            tc.verifyLessThan(rG.iter, rJ.iter);
            % Para esta matriz rho(GS) = rho(J)^2: GS necesita cerca de la mitad
            tc.verifyEqual(rG.iter / rJ.iter, 0.5, 'AbsTol', 0.05);
        end

        function sorConOmegaOptimo(tc)
            [w, its] = numerics.omegaOptimo(tc.A, tc.b);
            rG = numerics.gaussSeidel(tc.A, tc.b);
            rS = numerics.sor(tc.A, tc.b, w);
            tc.verifyGreaterThan(w, 1);
            tc.verifyLessThan(rS.iter, rG.iter / 2);
            tc.verifyEqual(min(its), rS.iter);
            % omega teórico para matrices consistentemente ordenadas
            rhoJ = max(abs(eig(numerics.matrizIteracion(tc.A, "jacobi"))));
            wTeorico = 2 / (1 + sqrt(1 - rhoJ^2));
            tc.verifyEqual(w, wTeorico, 'AbsTol', 0.1);
        end

        function noConvergenciaRespetaMaxIter(tc)
            r = numerics.jacobi(tc.A, tc.b, [], 1e-10, 5);
            tc.verifyFalse(r.convergio);
            tc.verifyEqual(r.iter, 5);
            tc.verifyNumElements(r.residuos, 6);
            % matriz para la que Jacobi diverge (rho > 1): se corta sin quedarse colgado
            r = numerics.jacobi([1 2; 3 1], [1; 1]);
            tc.verifyFalse(r.convergio);
        end

        function omegaFueraDeRango(tc)
            tc.verifyError(@() numerics.sor(tc.A, tc.b, 2), 'numerics:omegaInvalido');
            tc.verifyError(@() numerics.sor(tc.A, tc.b, 0), 'numerics:omegaInvalido');
        end

        function diagonalConCero(tc)
            tc.verifyError(@() numerics.jacobi([0 1; 1 2], [1; 1]), 'numerics:diagonalCero');
            tc.verifyError(@() numerics.gaussSeidel(ones(2, 3), [1; 1]), 'numerics:noCuadrada');
        end

        function radioEspectralIgualAEig(tc)
            for m = ["jacobi", "gaussSeidel"]
                T = numerics.matrizIteracion(tc.A, m);
                tc.verifyEqual(numerics.radioEspectral(T), max(abs(eig(T))), 'RelTol', 1e-6);
            end
            T = numerics.matrizIteracion(tc.A, "sor", 1.3);
            tc.verifyEqual(numerics.radioEspectral(T), max(abs(eig(T))), 'RelTol', 1e-4);
        end

        function matrizIteracionReproduceUnPaso(tc)
            % Un paso de Gauss-Seidel desde x0 es x1 = T*x0 + c
            x0 = ones(size(tc.b));
            T = numerics.matrizIteracion(tc.A, "gaussSeidel");
            c = numerics.gaussSeidel(tc.A, tc.b, zeros(size(tc.b)), 1e-300, 1).x;
            x1 = numerics.gaussSeidel(tc.A, tc.b, x0, 1e-300, 1).x;
            tc.verifyEqual(x1, T*x0 + c, 'AbsTol', 1e-12);
        end
    end
end
