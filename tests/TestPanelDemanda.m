classdef TestPanelDemanda < matlab.unittest.TestCase
%TESTPANELDEMANDA  Pruebas de ui.panelDemanda dentro de una ventana de prueba.

    properties
        Raiz
        App
    end

    methods (TestClassSetup)
        function agregarRuta(tc)
            tc.Raiz = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(tc.Raiz, 'src')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(tc.Raiz, 'tests')));
        end
    end

    methods (TestMethodSetup)
        function abrirVentana(tc)
            tc.App = AppPrueba(tc.Raiz, @ui.panelDemanda);
            tc.addTeardown(@() delete(tc.App));
        end
    end

    methods (Test)
        function cargaDatosDeEjemplo(tc)
            tc.App.Panel.cargar(fullfile(tc.Raiz, 'data'), '');
            p = tc.App.Panel;
            tc.verifyEqual(height(p.tablaDatos.Data), 720);
            tc.verifyEqual(size(p.tablaVolumen.Data), [8 8]);
            tc.verifyNumElements(p.tienda.Items, 8);
            tc.verifyEqual(p.desde.Value, 91);
            tc.verifyNotEmpty(findobj(p.ejes, 'DisplayName', 'Curva ajustada'));
        end

        function horizonteTieneLosDiasPedidos(tc)
            tc.App.Panel.cargar(fullfile(tc.Raiz, 'data'), '');
            tc.verifyEqual(tc.App.Datos.horizonte, [90.5 97.5]);
            tc.App.Panel.dias.Value = 14;
            tc.App.Panel.actualizar();
            tc.verifyEqual(diff(tc.App.Datos.horizonte), 14);
        end

        function cambiarModeloActualizaElAjuste(tc)
            tc.App.Panel.cargar(fullfile(tc.Raiz, 'data'), '');
            tc.App.Panel.base.Value = 'lineal';
            tc.App.Resultado = struct('costo', 1);          % resultado anterior
            tc.App.Panel.actualizar();
            tc.verifyNumElements(tc.App.Datos.ajustes(1).ajuste.coef, 2);
            tc.verifyEmpty(tc.App.Resultado);               % ya no corresponde
        end

        function archivoMaloConservaLosDatosAnteriores(tc)
            tc.App.Panel.cargar(fullfile(tc.Raiz, 'data'), '');
            antes = tc.App.Datos;
            tc.App.Resultado = struct('costo', 1);
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            malo = fullfile(f.Folder, 'malo.csv');
            writelines(["dia,nodo,unidades"; "1,T1,-5"], malo);
            tc.App.Panel.cargar(fullfile(tc.Raiz, 'data'), malo);
            tc.verifyEqual(tc.App.Datos.demanda, antes.demanda);
            tc.verifyNotEmpty(tc.App.Resultado);
            tc.verifyEqual(tc.App.Panel.estado.Text, 'No se pudo cargar el archivo.');
        end

        function pocosRegistrosNoCierraLaVentana(tc)
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            corto = fullfile(f.Folder, 'corto.csv');
            writelines(["dia,nodo,unidades"; "1,T1,5"; "2,T1,6"], corto);
            tc.App.Panel.cargar(fullfile(tc.Raiz, 'data'), corto);
            tc.verifyTrue(isvalid(tc.App.Figura));
            tc.verifyEmpty(tc.App.Datos);
        end

        function sinDatosActualizarNoFalla(tc)
            tc.verifyWarningFree(@() tc.App.Panel.actualizar());
        end
    end
end
