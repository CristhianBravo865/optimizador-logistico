classdef TestRed < matlab.unittest.TestCase
%TESTRED  Pruebas de models.Red.

    properties
        Raiz
    end

    methods (TestClassSetup)
        function agregarRuta(tc)
            tc.Raiz = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(tc.Raiz, 'src')));
        end
    end

    methods (Static)
        function red = redLineal()
            % A1 --(g=1)-- T1 --(g=2)-- T2   (capacidad / (costo * distancia))
            nodos = table(["A1"; "T1"; "T2"], ["Almacén"; "Uno"; "Dos"], ["almacen"; "venta"; "venta"], ...
                [100; 0; 0], [0; 1; 2], [0; 0; 0], 'VariableNames', ["id", "nombre", "tipo", "oferta", "x", "y"]);
            rutas = table(["A1"; "T1"], ["T1"; "T2"], [10; 5], [10; 10], [1; 1], ...
                'VariableNames', ["origen", "destino", "distancia_km", "capacidad", "costo_unit"]);
            red = models.Red(nodos, rutas);
        end
    end

    methods (Test)
        function laplacianaSimetricaDefinidaPositiva(tc)
            [n, r] = datos.cargarDatos(fullfile(tc.Raiz, 'data'));
            red = models.Red(n, r);
            [L, orden] = red.laplacianaReducida();
            tc.verifySize(L, [9 9]);
            tc.verifyFalse(any(orden == "A1"));
            tc.verifyEqual(L, L', 'AbsTol', 1e-12);
            tc.verifyGreaterThan(min(eig(L)), 0);
            % diagonal dominante: |L_ii| >= suma |L_ij|, estricta en los vecinos de A1
            holgura = diag(L) - (sum(abs(L), 2) - diag(L));
            tc.verifyGreaterThanOrEqual(holgura, -1e-12);
            tc.verifyGreaterThan(max(holgura), 0);
        end

        function conservacionDeFlujo(tc)
            [n, r, d] = datos.cargarDatos(fullfile(tc.Raiz, 'data'));
            red = models.Red(n, r);
            vol = models.volumenDemanda(models.modeloDemanda(d), [90.5 97.5]);
            vol.volumen = vol.volumen / 7;
            [L, ~] = red.laplacianaReducida();
            [s, ~, sTotal] = red.fuentes(vol);
            F = red.flujos(L \ s);
            tc.verifyEqual(red.netoPorNodo(F), sTotal, 'AbsTol', 1e-9);
            tc.verifyEqual(sum(sTotal), 0, 'AbsTol', 1e-9);
        end

        function redDesconectadaLanzaError(tc)
            red = tc.redLineal().sinRuta(2);          % T2 queda aislada
            tc.verifyFalse(red.esConexa());
            tc.verifyError(@() red.laplacianaReducida(), 'models:redDesconectada');
        end

        function costoTotalCasoSimple(tc)
            red = tc.redLineal();
            [L, orden] = red.laplacianaReducida();
            tc.verifyEqual(orden, ["T1"; "T2"]);
            tc.verifyEqual(L, [3 -2; -2 2], 'AbsTol', 1e-12);
            vol = table(["T1"; "T2"], [4; 6], 'VariableNames', ["nodo", "volumen"]);
            [s, ~, sTotal] = red.fuentes(vol);
            tc.verifyEqual(sTotal, [10; -4; -6]);
            F = red.flujos(L \ s);
            % A1 manda 10 a T1 y T1 pasa 6 a T2 (los signos dicen la dirección)
            tc.verifyEqual(F.flujo, [10; 6], 'AbsTol', 1e-12);
            tc.verifyEqual(red.costoTotal(F), 10*10*1 + 6*5*1, 'AbsTol', 1e-12);
            tc.verifyEqual(red.saturacion(F), [1; 0.6], 'AbsTol', 1e-12);
        end

        function variantesNoModificanLaOriginal(tc)
            red = tc.redLineal();
            r2 = red.conCapacidad(1, 2);
            tc.verifyEqual(r2.Rutas.capacidad(1), 20);
            tc.verifyEqual(red.Rutas.capacidad(1), 10);
            tc.verifyEqual(height(red.sinRuta(1).Rutas), 1);
            tc.verifyEqual(height(red.Rutas), 2);
        end

        function errores(tc)
            red = tc.redLineal();
            n = red.Nodos;  r = red.Rutas;
            r.destino(1) = "X9";
            tc.verifyError(@() models.Red(n, r), 'models:nodoDesconocido');
            n2 = n;  n2.tipo(:) = "venta";
            tc.verifyError(@() models.Red(n2, red.Rutas), 'models:sinAlmacen');
            mala = table("A1", 5, 'VariableNames', ["nodo", "volumen"]);
            tc.verifyError(@() red.fuentes(mala), 'models:demandaDesconocida');
        end
    end
end
