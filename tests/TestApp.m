classdef TestApp < matlab.unittest.TestCase
%TESTAPP  Prueba de la ventana completa: demanda -> red -> escenarios -> exportar.

    properties
        Raiz
        App
    end

    methods (TestClassSetup)
        function agregarRuta(tc)
            tc.Raiz = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(tc.Raiz, 'src')));
        end
    end

    methods (TestMethodSetup)
        function abrir(tc)
            tc.App = ui.App(tc.Raiz);
            tc.addTeardown(@() delete(tc.App));
        end
    end

    methods (Test)
        function abreConDatosDeEjemplo(tc)
            tc.verifyNumElements(tc.App.Pestanas.Children, 3);
            tc.verifyEqual(height(tc.App.Datos.demanda), 720);
            tc.verifyEmpty(tc.App.Resultado);
        end

        function flujoCompleto(tc)
            p = tc.App.Paneles;
            p.red.calcular();
            res = tc.App.Resultado;
            tc.verifyNotEmpty(res);
            tc.verifyTrue(res.solucion.convergio);
            tc.verifyEqual(height(p.red.tablaFlujos.Data), 17);
            tc.verifyEqual(height(p.red.tablaMetodos.Data), 3);

            p.escenarios.refrescar();
            p.escenarios.evaluar();
            tc.verifyNotEmpty(tc.App.Escenarios);
            tc.verifySubstring(p.escenarios.recomendacion.Value{1}, 'de demanda');
            tc.verifyEqual(height(p.escenarios.tabla.Data), height(tc.App.Escenarios));
            tc.verifyNumElements(p.escenarios.ejes.YTickLabel, min(12, sum(tc.App.Escenarios.crecimiento_pct == 40)));

            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            archivos = p.escenarios.exportar(f.Folder);
            tc.verifyTrue(all(isfile(archivos)));
            tc.verifyTrue(any(endsWith(archivos, "escenarios.csv")));
            tc.verifyTrue(any(endsWith(archivos, "red.png")));
        end

        function cambiarMetodoYOmega(tc)
            p = tc.App.Paneles.red;
            p.metodo.Value = 'jacobi';
            p.calcular();
            tc.verifyEqual(tc.App.Resultado.metodo, "jacobi");
            p.omegaAuto.Value = false;
            p.omega.Value = 1.2;
            p.calcular();
            tc.verifyEqual(tc.App.Resultado.omega, 1.2);
        end

        function cambiarDemandaInvalidaElResultado(tc)
            tc.App.Paneles.red.calcular();
            tc.App.Paneles.demanda.dias.Value = 14;
            tc.App.Paneles.demanda.actualizar();
            tc.verifyEmpty(tc.App.Resultado);
            tc.App.alCambiarPestana(tc.App.Pestanas.Children(2));   % al volver a la pestaña Red
            tc.verifyEqual(diff(tc.App.Resultado.horizonte), 14);
        end

        function escenariosSinCalcularAvisa(tc)
            tc.App.Resultado = [];
            tc.verifyWarningFree(@() tc.App.Paneles.escenarios.evaluar());
            tc.verifyEmpty(tc.App.Escenarios);
        end
    end
end
