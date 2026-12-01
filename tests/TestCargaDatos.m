classdef TestCargaDatos < matlab.unittest.TestCase
%TESTCARGADATOS  Pruebas de generarDatos y datos.cargarDatos.

    properties
        Carpeta   % carpeta temporal con un dataset generado
    end

    methods (TestClassSetup)
        function agregarRuta(tc)
            raiz = fileparts(fileparts(mfilename('fullpath')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(raiz, 'src')));
            tc.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(raiz, 'data')));
        end
    end

    methods (TestMethodSetup)
        function crearDataset(tc)
            f = tc.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            tc.Carpeta = f.Folder;
            generarDatos(tc.Carpeta, 7, 0.20, 90);
        end
    end

    methods (Test)
        function cargaArchivosValidos(tc)
            [nodos, rutas, demanda] = datos.cargarDatos(tc.Carpeta);
            tc.verifyEqual(height(nodos), 10);
            tc.verifyEqual(height(rutas), 17);
            tc.verifyEqual(height(demanda), 8 * 90);
            tc.verifyClass(nodos.id, 'string');
            tc.verifyEqual(mean(isnan(demanda.unidades)), 0.20, 'AbsTol', 1e-12);
        end

        function generadorReproducible(tc)
            a = generarDatos(tc.Carpeta, 11, 0.2, 30);
            b = generarDatos(tc.Carpeta, 11, 0.2, 30);
            tc.verifyEqual(a.demanda, b.demanda);
            tc.verifyEqual(a.rutas, b.rutas);
        end

        function archivoDeDemandaAlternativo(tc)
            [~, ~, demanda] = datos.cargarDatos(tc.Carpeta, fullfile(tc.Carpeta, 'demanda_completa.csv'));
            tc.verifyFalse(any(isnan(demanda.unidades)));
        end

        function archivoNoEncontrado(tc)
            delete(fullfile(tc.Carpeta, 'rutas.csv'));
            tc.verifyError(@() datos.cargarDatos(tc.Carpeta), 'datos:archivoNoEncontrado');
        end

        function columnasFaltantes(tc)
            r = readtable(fullfile(tc.Carpeta, 'rutas.csv'));
            writetable(removevars(r, 'capacidad'), fullfile(tc.Carpeta, 'rutas.csv'));
            tc.verifyError(@() datos.cargarDatos(tc.Carpeta), 'datos:columnasFaltantes');
        end

        function valoresNegativos(tc)
            d = readtable(fullfile(tc.Carpeta, 'demanda_historica.csv'));
            d.unidades(1) = -5;
            writetable(d, fullfile(tc.Carpeta, 'demanda_historica.csv'));
            tc.verifyError(@() datos.cargarDatos(tc.Carpeta), 'datos:valorNegativo');
        end

        function archivoMalFormado(tc)
            archivo = fullfile(tc.Carpeta, 'demanda_historica.csv');
            writelines(["dia,nodo,unidades"; "1,T1,abc"; "2,T1,xyz"], archivo);
            tc.verifyError(@() datos.cargarDatos(tc.Carpeta), 'datos:valorNoNumerico');
        end

        function rutaANodoDesconocido(tc)
            r = readtable(fullfile(tc.Carpeta, 'rutas.csv'), 'TextType', 'string');
            r.destino(1) = "X9";
            writetable(r, fullfile(tc.Carpeta, 'rutas.csv'));
            tc.verifyError(@() datos.cargarDatos(tc.Carpeta), 'datos:nodoDesconocido');
        end

        function tipoDeNodoInvalido(tc)
            n = readtable(fullfile(tc.Carpeta, 'nodos.csv'), 'TextType', 'string');
            n.tipo(3) = "bodega";
            writetable(n, fullfile(tc.Carpeta, 'nodos.csv'));
            tc.verifyError(@() datos.cargarDatos(tc.Carpeta), 'datos:tipoInvalido');
        end
    end
end
