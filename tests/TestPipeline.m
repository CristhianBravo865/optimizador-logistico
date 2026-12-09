classdef TestPipeline < matlab.unittest.TestCase
%TESTPIPELINE  Prueba end-to-end de ejecutarPipeline, exportación y escenarios.

    properties
        Raiz
        Red
        Info      % dataset con y sin vacíos
    end

    methods (TestClassSetup)
        function preparar(tc)
            tc.Raiz = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(tc.Raiz, 'src')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(tc.Raiz, 'data')));
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            tc.Info = generarDatos(f.Folder, 2026, 0.20, 90);
            tc.Red = models.Red(tc.Info.nodos, tc.Info.rutas);
        end
    end

    methods (Test)
        function datosCompletos(tc)
            res = ejecutarPipeline(tc.Red, tc.Info.completa, [90.5 97.5], "sor");
            tc.verifyTrue(all(res.iterativos.convergio));
            tc.verifyLessThan(res.balanceMax, 1e-6);
            % la misma solución que con el operador \ de MATLAB
            [L, ~] = tc.Red.laplacianaReducida();
            v = table(res.volumenes.nodo, res.volumenes.diario, 'VariableNames', ["nodo", "volumen"]);
            ref = tc.Red.flujos(L \ tc.Red.fuentes(v));
            tc.verifyEqual(res.flujos.flujo, ref.flujo, 'AbsTol', 1e-6);
            % lo que despachan los almacenes es lo que piden las tiendas
            tc.verifyEqual(sum(res.almacenes.despacho), sum(res.volumenes.diario), 'RelTol', 1e-9);
            tc.verifyEqual(res.costo.horizonte, 7 * res.costo.diario, 'RelTol', 1e-12);
        end

        function veintePorCientoDeVacios(tc)
            rC = ejecutarPipeline(tc.Red, tc.Info.completa, [90.5 97.5]);
            rV = ejecutarPipeline(tc.Red, tc.Info.demanda, [90.5 97.5]);
            tc.verifyTrue(rV.solucion.convergio);
            tc.verifyLessThan(abs(rV.costo.diario - rC.costo.diario) / rC.costo.diario, 0.03);
        end

        function ordenDeLosMetodos(tc)
            res = ejecutarPipeline(tc.Red, tc.Info.demanda, [90.5 97.5]);
            it = res.iterativos.iteraciones;
            tc.verifyLessThan(it(2), it(1));          % Gauss-Seidel < Jacobi
            tc.verifyLessThan(it(3), it(2));          % SOR < Gauss-Seidel
            rho = res.iterativos.rho;
            tc.verifyLessThan(rho, 1);
            tc.verifyEqual(rho(2), rho(1)^2, 'RelTol', 1e-3);   % L es consistentemente ordenada
        end

        function metodoInvalido(tc)
            tc.verifyError(@() ejecutarPipeline(tc.Red, tc.Info.demanda, [90.5 97.5], "newton"), ...
                'pipeline:metodoInvalido');
        end

        function exportaCSVyPNG(tc)
            res = ejecutarPipeline(tc.Red, tc.Info.demanda, [90.5 97.5]);
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            fig = figure('Visible', 'off');  tc.addTeardown(@() close(fig));
            plot(1:3);
            archivos = datos.exportarResultados(res, f.Folder, struct('grafica', fig));
            tc.verifyNumElements(archivos, 6);
            tc.verifyTrue(all(isfile(archivos)));
            flujos = readtable(fullfile(f.Folder, 'flujos.csv'));
            tc.verifyEqual(height(flujos), 17);
            tc.verifyError(@() datos.exportarResultados([], f.Folder), 'datos:sinResultados');
        end

        function escenariosRecomiendan(tc)
            res = ejecutarPipeline(tc.Red, tc.Info.demanda, [90.5 97.5]);
            v = table(res.volumenes.nodo, res.volumenes.diario, 'VariableNames', ["nodo", "volumen"]);
            [esc, rec] = models.optimizarEscenarios(tc.Red, v);
            base = esc(esc.tipo == "demanda", :);
            tc.verifyEqual(base.costo_diario(1), res.costo.diario, 'RelTol', 1e-6);
            tc.verifyTrue(issorted(base.costo_diario));          % más demanda, más costo
            tc.verifyTrue(any(esc.tipo == "cierre"));
            tc.verifyNotEmpty(rec.texto);
            if ~isempty(rec.mejor)
                tc.verifyTrue(rec.mejor.factible);
            end
        end
    end
end
