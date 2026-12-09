classdef Red < handle
%RED  Red logística: almacenes, puntos de venta y rutas.
%
%   red = models.Red(nodosTbl, rutasTbl)
%   red = models.Red(nodosTbl, rutasTbl, referencia)
%
%   Modelo de potenciales (análogo a un circuito eléctrico):
%     conductancia de la ruta  g_ij = capacidad / (costo_unit * distancia_km)
%     flujo en la ruta         f_ij = g_ij * (p_i - p_j)        (unidades por día)
%     conservación en el nodo  sum_j g_ij (p_i - p_j) = s_i
%   s_i es negativo en las tiendas (su demanda diaria) y positivo en los almacenes.
%   El almacén de referencia tiene potencial 0 y entrega lo que falte para el balance;
%   al quitar su fila y su columna queda L*p = s con L simétrica definida positiva.
%   Las rutas más baratas y con más capacidad conducen más flujo.
%
%   Entradas:
%     nodosTbl   : tabla id, nombre, tipo (almacen|venta), oferta, x, y
%     rutasTbl   : tabla origen, destino, distancia_km, capacidad, costo_unit
%     referencia : id del nodo de referencia (por defecto, el primer almacén)
%
%   Errores:
%     models:nodoDesconocido   una ruta usa un nodo que no existe
%     models:sinAlmacen        no hay almacenes
%     models:redDesconectada   algún nodo no está unido a la referencia
%     models:demandaDesconocida el volumen trae nodos que no son tiendas de la red

    properties
        Nodos       table
        Rutas       table
        Referencia  string
    end

    properties (Dependent)
        Conductancia    % g por ruta (vector columna)
        NumNodos
    end

    methods
        function obj = Red(nodosTbl, rutasTbl, referencia)
            obj.Nodos = nodosTbl;
            obj.Nodos.id = string(obj.Nodos.id);
            obj.Nodos.tipo = string(obj.Nodos.tipo);
            obj.Rutas = rutasTbl;
            obj.Rutas.origen = string(obj.Rutas.origen);
            obj.Rutas.destino = string(obj.Rutas.destino);
            if ~all(ismember([obj.Rutas.origen; obj.Rutas.destino], obj.Nodos.id))
                error('models:nodoDesconocido', 'Hay rutas con nodos que no existen.');
            end
            almacenes = obj.Nodos.id(obj.Nodos.tipo == "almacen");
            if isempty(almacenes)
                error('models:sinAlmacen', 'La red necesita al menos un almacén.');
            end
            if nargin < 3 || isempty(referencia)
                referencia = almacenes(1);
            end
            obj.Referencia = string(referencia);
        end

        function g = get.Conductancia(obj)
            g = obj.Rutas.capacidad ./ (obj.Rutas.costo_unit .* obj.Rutas.distancia_km);
        end

        function n = get.NumNodos(obj)
            n = height(obj.Nodos);
        end

        function [io, id] = indicesRutas(obj)
            %INDICESRUTAS  Posición (en Nodos) del origen y del destino de cada ruta.
            [~, io] = ismember(obj.Rutas.origen, obj.Nodos.id);
            [~, id] = ismember(obj.Rutas.destino, obj.Nodos.id);
        end

        function tf = esConexa(obj)
            %ESCONEXA  true si todos los nodos están unidos al de referencia (búsqueda en anchura).
            [io, id] = obj.indicesRutas();
            visitado = false(obj.NumNodos, 1);
            cola = find(obj.Nodos.id == obj.Referencia);
            visitado(cola) = true;
            while ~isempty(cola)
                k = cola(1);  cola(1) = [];
                vecinos = [id(io == k); io(id == k)];
                nuevos = vecinos(~visitado(vecinos));
                visitado(nuevos) = true;
                cola = [cola; nuevos]; %#ok<AGROW>
            end
            tf = all(visitado);
        end

        function [L, orden] = laplacianaReducida(obj)
            %LAPLACIANAREDUCIDA  Laplaciana ponderada sin la fila y la columna de la referencia.
            %   L(i,i) = suma de las conductancias de las rutas del nodo i
            %   L(i,j) = -g_ij si hay ruta entre i y j
            %   Salidas: L ((n-1) x (n-1), simétrica definida positiva), orden (ids de sus filas)
            %   Complejidad: O(n^2 + rutas)
            if ~obj.esConexa()
                error('models:redDesconectada', ...
                    'La red no es conexa: hay nodos sin camino hacia %s.', obj.Referencia);
            end
            [io, id] = obj.indicesRutas();
            g = obj.Conductancia;
            n = obj.NumNodos;
            Lc = zeros(n);
            for k = 1:height(obj.Rutas)
                i = io(k);  j = id(k);
                Lc(i, i) = Lc(i, i) + g(k);
                Lc(j, j) = Lc(j, j) + g(k);
                Lc(i, j) = Lc(i, j) - g(k);
                Lc(j, i) = Lc(j, i) - g(k);
            end
            quedan = obj.Nodos.id ~= obj.Referencia;
            L = Lc(quedan, quedan);
            orden = obj.Nodos.id(quedan);
        end

        function [s, orden, sTotal] = fuentes(obj, volDiario)
            %FUENTES  Lado derecho s del sistema a partir de la demanda diaria de cada tienda.
            %   volDiario : tabla nodo, volumen (unidades por día)
            %   Las tiendas tienen s = -demanda. El total se reparte entre los almacenes en
            %   proporción a su oferta; el de referencia queda fuera del sistema.
            %   Salidas: s (sin la referencia), orden (ids), sTotal (todos los nodos, suma 0)
            ok = ismember(string(volDiario.nodo), obj.Nodos.id(obj.Nodos.tipo == "venta"));
            if ~all(ok)
                error('models:demandaDesconocida', 'El volumen trae nodos que no son tiendas de la red.');
            end
            sTotal = zeros(obj.NumNodos, 1);
            [~, pos] = ismember(string(volDiario.nodo), obj.Nodos.id);
            sTotal(pos) = -volDiario.volumen;
            esAlm = obj.Nodos.tipo == "almacen";
            oferta = obj.Nodos.oferta(esAlm);
            if sum(oferta) <= 0
                oferta = ones(size(oferta));
            end
            sTotal(esAlm) = -sum(sTotal) * oferta / sum(oferta);
            quedan = obj.Nodos.id ~= obj.Referencia;
            s = sTotal(quedan);
            orden = obj.Nodos.id(quedan);
        end

        function F = flujos(obj, p)
            %FLUJOS  Flujo en cada ruta a partir de los potenciales p (sin la referencia).
            %   Un flujo positivo va de origen a destino.
            %   Salida: tabla origen, destino, flujo, capacidad, saturacion, costo (por día)
            %   Complejidad: O(rutas)
            pc = zeros(obj.NumNodos, 1);
            pc(obj.Nodos.id ~= obj.Referencia) = p(:);
            [io, id] = obj.indicesRutas();
            flujo = obj.Conductancia .* (pc(io) - pc(id));
            F = table(obj.Rutas.origen, obj.Rutas.destino, flujo, obj.Rutas.capacidad, ...
                abs(flujo) ./ obj.Rutas.capacidad, ...
                obj.Rutas.costo_unit .* obj.Rutas.distancia_km .* abs(flujo), ...
                'VariableNames', ["origen", "destino", "flujo", "capacidad", "saturacion", "costo"]);
        end

        function C = costoTotal(obj, F)
            %COSTOTOTAL  Costo de transporte por día:  sum c_ij * L_ij * |f_ij|.   O(rutas)
            C = sum(obj.Rutas.costo_unit .* obj.Rutas.distancia_km .* abs(F.flujo));
        end

        function S = saturacion(~, F)
            %SATURACION  Relación |flujo| / capacidad por ruta.   O(rutas)
            S = abs(F.flujo) ./ F.capacidad;
        end

        function neto = netoPorNodo(obj, F)
            %NETOPORNODO  Lo que sale menos lo que entra en cada nodo (debe ser igual a s).
            [io, id] = obj.indicesRutas();
            neto = accumarray(io, F.flujo, [obj.NumNodos 1]) - accumarray(id, F.flujo, [obj.NumNodos 1]);
        end

        function r = sinRuta(obj, k)
            %SINRUTA  Copia de la red sin la ruta k (para evaluar su cierre).
            rutas = obj.Rutas;  rutas(k, :) = [];
            r = models.Red(obj.Nodos, rutas, obj.Referencia);
        end

        function r = conCapacidad(obj, k, factor)
            %CONCAPACIDAD  Copia de la red con la capacidad de la ruta k multiplicada por factor.
            rutas = obj.Rutas;  rutas.capacidad(k) = rutas.capacidad(k) * factor;
            r = models.Red(obj.Nodos, rutas, obj.Referencia);
        end

        function nombres = nombresRutas(obj)
            %NOMBRESRUTAS  Etiquetas "origen-destino" de las rutas.
            nombres = obj.Rutas.origen + "-" + obj.Rutas.destino;
        end
    end
end
