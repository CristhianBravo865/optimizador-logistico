# IV. Marco teórico: modelo de red y métodos iterativos

## 4.1 Modelo de potencial de la red

La red tiene nodos (almacenes y puntos de venta) unidos por rutas. Cada ruta `(i, j)` tiene una capacidad
`cap`, un costo por unidad y kilómetro `c` y una distancia `l`. A cada ruta se le asigna una conductancia

    g_ij = cap_ij / (c_ij * l_ij)

de modo que una ruta ancha y barata conduce más flujo. El flujo por la ruta es proporcional a la diferencia de
potencial entre sus extremos, `f_ij = g_ij (p_i - p_j)`, igual que la corriente en un circuito.

**Conservación del flujo.** En cada nodo lo que sale menos lo que entra es igual a su fuente `s_i`
(positiva en los almacenes, negativa en los puntos de venta, que reciben su demanda). Sumando sobre las rutas
se obtiene el sistema

    L p = s,     L_ii = suma de g_ij de las rutas del nodo i,     L_ij = -g_ij

`L` es la laplaciana ponderada de la red. Es singular porque los potenciales se definen salvo una constante,
así que se fija `p = 0` en un nodo de referencia (el almacén A1) y se elimina su fila y su columna. Si la red
es conexa, la **laplaciana reducida** es simétrica, definida positiva y de diagonal débilmente dominante [1], [4].

Con los potenciales se calculan los flujos, la **saturación** `|f| / cap` de cada ruta y el **costo diario**
`suma de c * l * |f|`. La oferta total se reparte entre los almacenes en proporción a su capacidad de oferta.

## 4.2 Métodos iterativos

Se descompone `L = D - E - F`, con `D` la diagonal, `-E` la parte estrictamente inferior y `-F` la superior.

| Método | Iteración | Matriz de iteración |
|---|---|---|
| Jacobi | `x(k+1) = D^-1 (b + (E + F) x(k))` | `T_J = D^-1 (E + F)` |
| Gauss-Seidel | usa en cada paso los valores ya actualizados | `T_GS = (D - E)^-1 F` |
| SOR | promedio ponderado con factor `w` entre el valor anterior y el de Gauss-Seidel | `T_w = (D - wE)^-1 ((1-w) D + wF)` |

Un método iterativo converge para cualquier punto inicial si y solo si el **radio espectral** de su matriz de
iteración es menor que 1, y la rapidez de convergencia es mayor cuanto más pequeño es [1], [2]. Para matrices
simétricas definidas positivas Gauss-Seidel converge y SOR converge para `0 < w < 2`.

Cuando la matriz es consistentemente ordenada se cumple `rho_GS = rho_J^2`, y el factor óptimo de SOR es

    w_opt = 2 / (1 + sqrt(1 - rho_J^2))

[4]. En el software el radio espectral se estima con el **método de la potencia** aplicado a la matriz de
iteración, y `w` se busca también con un barrido de 1 a 1.95.

**Criterio de parada.** Se detiene cuando el residuo relativo `||b - A x(k)|| / ||b||` baja de `1e-10` o
cuando se llega al máximo de iteraciones.

## 4.3 Optimizador de escenarios

Sobre la solución base se evalúan tres tipos de cambio: crecimiento de la demanda en un porcentaje, ampliación
de la capacidad de la ruta más saturada y cierre de cada ruta (solo si la red sigue conexa). Cada escenario
vuelve a resolver el sistema con SOR y se recomienda el de menor costo que no deje rutas por encima del 100 %.

## Referencias

[1] R. L. Burden, J. D. Faires y A. M. Burden, *Numerical Analysis*, 10th ed. Boston, MA, USA: Cengage Learning, 2016.

[2] S. C. Chapra y R. P. Canale, *Métodos numéricos para ingenieros*, 7.a ed. Ciudad de México, México: McGraw-Hill, 2015.

[4] Y. Saad, *Iterative Methods for Sparse Linear Systems*, 2nd ed. Philadelphia, PA, USA: SIAM, 2003.
