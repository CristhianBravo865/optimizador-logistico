classdef TestIntegracion < matlab.unittest.TestCase
%TESTINTEGRACION  Pruebas de numerics.trapecio, numerics.simpson y numerics.romberg.

    methods (TestClassSetup)
        function agregarRuta(tc)
            raiz = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(raiz, 'src')));
        end
    end

    methods (Test)
        function integralesConocidas(tc)
            tc.verifyEqual(numerics.simpson(@sin, 0, pi, 64), 2, 'AbsTol', 1e-6);
            tc.verifyEqual(numerics.trapecio(@sin, 0, pi, 1000), 2, 'AbsTol', 1e-5);
            tc.verifyEqual(numerics.romberg(@exp, 0, 1, 1e-10), exp(1) - 1, 'AbsTol', 1e-10);
            % Simpson es exacto para polinomios de grado <= 3
            tc.verifyEqual(numerics.simpson(@(x) x.^3 - 2*x + 1, 0, 2, 2), 2, 'AbsTol', 1e-12);
        end

        function ordenConvergenciaTrapecio(tc)
            e = arrayfun(@(n) abs(numerics.trapecio(@exp, 0, 1, n) - (exp(1) - 1)), [8 16 32 64]);
            orden = log2(e(1:end-1) ./ e(2:end));
            tc.verifyEqual(orden, 2*ones(1, 3), 'AbsTol', 0.05);
        end

        function ordenConvergenciaSimpson(tc)
            e = arrayfun(@(n) abs(numerics.simpson(@exp, 0, 1, n) - (exp(1) - 1)), [8 16 32 64]);
            orden = log2(e(1:end-1) ./ e(2:end));
            tc.verifyEqual(orden, 4*ones(1, 3), 'AbsTol', 0.1);
        end

        function rombergMenosEvaluaciones(tc)
            exacto = 2;
            [I, ~, nR] = numerics.romberg(@sin, 0, pi, 1e-10);
            tc.verifyEqual(I, exacto, 'AbsTol', 1e-10);
            % Subintervalos que necesita Simpson para el mismo error
            n = 2;
            while abs(numerics.simpson(@sin, 0, pi, n) - exacto) > 1e-10
                n = 2 * n;
            end
            tc.verifyLessThan(nR, n + 1);
        end

        function tablaDeRombergEsTriangular(tc)
            [~, T] = numerics.romberg(@exp, 0, 1, 1e-12);
            tc.verifyEqual(size(T, 1), size(T, 2));
            tc.verifyTrue(istril(T));
            % La primera columna es el trapecio con 1, 2, 4, ... subintervalos
            tc.verifyEqual(T(3, 1), numerics.trapecio(@exp, 0, 1, 4), 'AbsTol', 1e-14);
        end

        function igualAIntegralDeMatlab(tc)
            d = @(t) 50 + 0.8*t - 0.004*t.^2 + 6*sin(2*pi*t/7) - 3*cos(2*pi*t/7);
            ref = integral(d, 0, 30);
            tc.verifyEqual(numerics.simpson(d, 0, 30, 300), ref, 'RelTol', 1e-8);
            tc.verifyEqual(numerics.romberg(d, 0, 30, 1e-9), ref, 'RelTol', 1e-9);
        end

        function simpsonConNImpar(tc)
            tc.verifyError(@() numerics.simpson(@sin, 0, 1, 5), 'numerics:nImpar');
        end

        function nNoValido(tc)
            tc.verifyError(@() numerics.trapecio(@sin, 0, 1, 0), 'numerics:nInvalido');
            tc.verifyError(@() numerics.simpson(@sin, 0, 1, 2.5), 'numerics:nInvalido');
        end
    end
end
