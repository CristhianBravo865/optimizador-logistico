classdef TestMinimosCuadrados < matlab.unittest.TestCase
%TESTMINIMOSCUADRADOS  Pruebas de numerics.matrizDiseno, numerics.cholesky y numerics.minimosCuadrados.

    methods (TestClassSetup)
        function agregarRuta(tc)
            raiz = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(raiz, 'src')));
        end
    end

    properties (Constant)
        CoefReal = [50; 0.8; -0.004; 6; -3];   % a0, a1, a2, b1, b2
    end

    methods (Test)
        function recuperaCoeficientesConRuido(tc)
            rng(1);
            t = (1:90)';
            y = numerics.matrizDiseno(t, "cuad_estacional") * tc.CoefReal + randn(90, 1);
            aj = numerics.minimosCuadrados(t, y, "cuad_estacional");
            tc.verifyEqual(aj.coef, tc.CoefReal, 'AbsTol', [1; 0.05; 6e-4; 0.4; 0.4]);
            tc.verifyEqual(aj.rmse, 1, 'AbsTol', 0.2);   % el RMSE se parece al ruido
            tc.verifyGreaterThan(aj.r2, 0.9);
        end

        function igualAlOperadorBackslash(tc)
            rng(2);
            t = (1:60)';
            y = numerics.matrizDiseno(t, "cuad_estacional") * tc.CoefReal + 2*randn(60, 1);
            aj = numerics.minimosCuadrados(t, y, "cuad_estacional");
            cRef = numerics.matrizDiseno(t, "cuad_estacional") \ y;
            tc.verifyEqual(aj.coef, cRef, 'RelTol', 1e-8);
        end

        function ignoraDiasFaltantes(tc)
            rng(3);
            t = (1:90)';
            y = numerics.matrizDiseno(t, "cuad_estacional") * tc.CoefReal + randn(90, 1);
            vacios = randperm(90, 18);                 % 20% de días sin dato
            yv = y;  yv(vacios) = NaN;
            aj = numerics.minimosCuadrados(t, yv, "cuad_estacional");
            tc.verifyEqual(aj.n, 72);
            tc.verifyEqual(aj.f(t), numerics.matrizDiseno(t, "cuad_estacional") * tc.CoefReal, 'AbsTol', 1.5);
        end

        function modeloEvaluaConLaFormaDeLaEntrada(tc)
            aj = numerics.minimosCuadrados((1:10)', 2*(1:10)' + 1, "lineal");
            tc.verifyEqual(aj.coef, [1; 2], 'AbsTol', 1e-10);
            tc.verifyEqual(aj.f([0 5 10]), [1 11 21], 'AbsTol', 1e-10);
            tc.verifyEqual(aj.rmse, 0, 'AbsTol', 1e-10);
        end

        function pocosDatosLanzaError(tc)
            tc.verifyError(@() numerics.minimosCuadrados([1 2 3], [1 2 3], "cuad_estacional"), ...
                'numerics:pocosDatos');
        end

        function baseInvalidaLanzaError(tc)
            tc.verifyError(@() numerics.matrizDiseno(1:5, "cubica"), 'numerics:baseInvalida');
        end

        function choleskyIgualAlBackslash(tc)
            rng(4);
            B = rand(6);
            M = B'*B + 6*eye(6);
            b = rand(6, 1);
            [x, L] = numerics.cholesky(M, b);
            tc.verifyEqual(x, M \ b, 'RelTol', 1e-10);
            tc.verifyEqual(L*L', M, 'AbsTol', 1e-10);
            tc.verifyTrue(istril(L));
        end

        function choleskyMatrizNoDefinidaPositiva(tc)
            tc.verifyError(@() numerics.cholesky([1 2; 2 1], [1; 1]), 'numerics:noDefinidaPositiva');
        end

        function choleskyMatrizNoSimetrica(tc)
            tc.verifyError(@() numerics.cholesky([4 1; 0 3], [1; 1]), 'numerics:noSimetrica');
        end
    end
end
