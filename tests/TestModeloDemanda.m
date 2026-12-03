classdef TestModeloDemanda < matlab.unittest.TestCase
%TESTMODELODEMANDA  Pruebas de models.modeloDemanda y models.volumenDemanda
%   con el dataset generado (coeficientes reales conocidos).

    properties
        Info      % salida de generarDatos
        Dem       % ajustes con 20% de vacíos
    end

    methods (TestClassSetup)
        function prepararDatos(tc)
            raiz = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(raiz, 'src')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(raiz, 'data')));
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            tc.Info = generarDatos(f.Folder, 2026, 0.20, 90);
            tc.Dem = models.modeloDemanda(tc.Info.demanda, "cuad_estacional");
        end
    end

    methods (Test)
        function unAjustePorTienda(tc)
            tc.verifyEqual(numel(tc.Dem), 8);
            tc.verifyEqual(sum([tc.Dem.nDatos]) + sum([tc.Dem.nFaltantes]), 720);
            tc.verifyEqual(sum([tc.Dem.nFaltantes]), 144);
        end

        function curvaCercanaALaReal(tc)
            t = (1:90)';
            w = 2*pi/7;
            A = [ones(90,1), t, t.^2, sin(w*t), cos(w*t)];
            for i = 1:numel(tc.Dem)
                c = tc.Info.coeficientes{tc.Info.coeficientes.nodo == tc.Dem(i).nodo, 2:end}';
                real = A * c;
                err = sqrt(mean((tc.Dem(i).ajuste.f(t) - real).^2));
                tc.verifyLessThan(err, 1.5, "Tienda " + tc.Dem(i).nodo);   % ruido de 3 unidades
                tc.verifyLessThan(tc.Dem(i).ajuste.rmse, 4);
            end
        end

        function volumenIgualAIntegralDeMatlab(tc)
            vol = models.volumenDemanda(tc.Dem, [90.5 97.5], "simpson");
            for i = 1:numel(tc.Dem)
                ref = integral(@(t) max(tc.Dem(i).ajuste.f(t), 0), 90.5, 97.5);
                tc.verifyEqual(vol.volumen(i), ref, 'RelTol', 1e-6);
            end
        end

        function semanaEquivaleALaSumaDiaria(tc)
            % Días 91 a 97: el volumen integrado se parece a sumar los 7 días
            vol = models.volumenDemanda(tc.Dem, [90.5 97.5]);
            suma = arrayfun(@(d) sum(max(d.ajuste.f(91:97), 0)), tc.Dem(:));
            tc.verifyEqual(vol.volumen, suma, 'RelTol', 1e-3);
        end

        function metodosCoinciden(tc)
            % Semana siguiente: todas las curvas son positivas (función suave)
            vs = models.volumenDemanda(tc.Dem, [90.5 97.5], "simpson", 70);
            vr = models.volumenDemanda(tc.Dem, [90.5 97.5], "romberg", 1e-7);
            vt = models.volumenDemanda(tc.Dem, [90.5 97.5], "trapecio", 700);
            tc.verifyEqual(vs.volumen, vr.volumen, 'RelTol', 1e-7);
            tc.verifyEqual(vt.volumen, vr.volumen, 'RelTol', 1e-5);
        end

        function demandaExtrapoladaNegativaSeCorta(tc)
            % A 30 días la parábola de alguna tienda baja de cero: el volumen
            % integra max(d, 0) y nunca resulta negativo.
            tt = linspace(91, 120, 500);
            hayNegativa = arrayfun(@(d) any(d.ajuste.f(tt) < 0), tc.Dem);
            tc.assumeTrue(any(hayNegativa), "El dataset no tiene curvas negativas en el horizonte");
            vol = models.volumenDemanda(tc.Dem, [91 120], "simpson", 600);
            tc.verifyGreaterThanOrEqual(vol.volumen, 0);
            i = find(hayNegativa, 1);
            ref = integral(@(t) max(tc.Dem(i).ajuste.f(t), 0), 91, 120);
            tc.verifyEqual(vol.volumen(i), ref, 'RelTol', 1e-4);   % la esquina reduce la precisión
        end

        function datosCompletosVsConVacios(tc)
            demC = models.modeloDemanda(tc.Info.completa, "cuad_estacional");
            vC = models.volumenDemanda(demC, [90.5 97.5]);
            vV = models.volumenDemanda(tc.Dem, [90.5 97.5]);
            cambio = abs(vV.volumen - vC.volumen) ./ vC.volumen;
            tc.verifyLessThan(max(cambio), 0.05);   % el 20% de vacíos cambia el volumen menos de 5%
        end

        function horizonteInvalido(tc)
            tc.verifyError(@() models.volumenDemanda(tc.Dem, [97 91]), 'models:horizonteInvalido');
            tc.verifyError(@() models.volumenDemanda(tc.Dem, [90.5 97.5], "gauss"), 'models:metodoInvalido');
        end
    end
end
