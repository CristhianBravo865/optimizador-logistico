# Reporte QA: red, métodos iterativos y sistema completo

**Fecha de las mediciones:** 08/12/2026
**Entorno:** MATLAB R2026a en Windows 11, y GitHub Actions en Linux con la versión más reciente de MATLAB

Este reporte completa el de datos, ajuste e integración con el modelo de red, los métodos iterativos, el
pipeline completo, los escenarios y la interfaz.

## 1. Resumen de toda la suite

| Clase de prueba | Qué comprueba | Pruebas | Pasan | Fallan | Tiempo (s) |
|---|---|---|---|---|---|
| TestEstructura | Paquetes, archivos y ayuda de cada función | 23 | 23 | 0 | 0.14 |
| TestCargaDatos | Lectura y validación de CSV | 9 | 9 | 0 | 2.81 |
| TestMinimosCuadrados | Cholesky, matriz de diseño y ajuste | 9 | 9 | 0 | 0.23 |
| TestIntegracion | Trapecio, Simpson y Romberg | 8 | 8 | 0 | 0.34 |
| TestModeloDemanda | Ajuste por nodo y volumen del horizonte | 8 | 8 | 0 | 0.42 |
| TestIterativos | Jacobi, Gauss-Seidel, SOR y radio espectral | 8 | 8 | 0 | 0.33 |
| TestRed | Laplaciana, conservación de flujo y costo | 6 | 6 | 0 | 0.49 |
| TestPipeline | Flujo completo, exportación y escenarios | 6 | 6 | 0 | 4.03 |
| TestPanelDemanda | Panel de demanda de la GUI | 6 | 6 | 0 | 5.24 |
| TestApp | Ventana completa de la carga a la exportación | 5 | 5 | 0 | 43.54 |
| **Total** | | **88** | **88** | **0** | **57.6** |

## 2. Pruebas unitarias de los métodos iterativos

| Prueba | Qué verifica | Resultado esperado | Resultado obtenido |
|---|---|---|---|
| igualAlOperadorBackslash | Jacobi, GS y SOR contra `A\b` en un sistema SPD | Diferencia relativa menor a 1e-8 | Pasa |
| gaussSeidelMenosIteracionesQueJacobi | Rapidez relativa | GS usa cerca de la mitad de las iteraciones de Jacobi (0.5 con tolerancia 0.05) | Pasa |
| sorConOmegaOptimo | SOR con el `w` del barrido | `w > 1`, menos de la mitad de las iteraciones de GS y `w` a 0.1 o menos del teórico | Pasa |
| noConvergenciaRespetaMaxIter | Límite de iteraciones muy bajo | Se detiene en `maxIter` y marca `convergio = false` | Pasa |
| omegaFueraDeRango | `w = 0` o `w = 2` | Error `numerics:omegaInvalido` | Pasa |
| diagonalConCero | Cero en la diagonal o matriz no cuadrada | Errores `numerics:diagonalCero` y `numerics:noCuadrada` | Pasa |
| radioEspectralIgualAEig | Método de la potencia | Igual a `max(abs(eig(T)))` con tolerancia relativa 1e-6 | Pasa |
| matrizIteracionReproduceUnPaso | `T x + c` contra un paso del método | Igual al paso calculado (tolerancia 1e-12) | Pasa |

## 3. Verificación matemática en la red de ejemplo

La red tiene 10 nodos (2 almacenes y 8 puntos de venta) y 17 rutas, así que la laplaciana reducida es de 9 x 9.

| Método | Iteraciones | Residuo final | Radio espectral |
|---|---|---|---|
| Jacobi | 303 | 9.44e-11 | 0.932 |
| Gauss-Seidel | 156 | 9.08e-11 | 0.869 |
| SOR (w = 1.50) | 34 | 8.22e-11 | 0.530 |

- `rho_J^2 = 0.932^2 = 0.869`, igual al radio de Gauss-Seidel, como predice la teoría para matrices
  consistentemente ordenadas.
- El `w` óptimo teórico es 1.468 y el del barrido es 1.50. Con `w = 1.95` SOR necesita 448 iteraciones.
- Con demanda +40 % la ruta A1-T1 llega a 102.8 %; ampliarla al doble la baja a 93.5 % con costo S/ 676.7 por día.
- El error de conservación de flujo (lo que entra menos lo que sale en cada nodo) es 1.54e-08.
- Costo de la red base: S/ 490.4 por día y S/ 3433.1 por semana. La ruta más cargada es A1-T1 con 73 %.

## 4. Pruebas de integración y de extremo a extremo

| Prueba | Escenario | Resultado esperado | Resultado obtenido |
|---|---|---|---|
| TestRed/conservacionDeFlujo | Red de ejemplo | Balance de cada nodo igual a su fuente con tolerancia 1e-9 | Pasa |
| TestRed/costoTotalCasoSimple | Red de 3 nodos calculada a mano | Laplaciana [3 -2; -2 2], flujos 10 y 6, costo 130 y saturación 1 y 0.6 | Pasa |
| TestRed/redDesconectadaLanzaError | Ruta que deja un nodo aislado | Error de red no conexa | Pasa |
| TestPipeline/datosCompletos | Datos sin vacíos | Los tres métodos convergen, balance menor a 1e-6 y costo semanal igual a 7 veces el diario | Pasa |
| TestPipeline/veintePorCientoDeVacios | 20 % de días sin dato | Converge y el costo diario cambia menos de 3 % | Pasa |
| TestPipeline/exportaCSVyPNG | Exportación a carpeta temporal | Se crean los CSV y PNG | Pasa |
| TestPipeline/ordenDeLosMetodos | Red de ejemplo | Iteraciones SOR < GS < Jacobi y `rho_GS = rho_J^2` | Pasa |
| TestPipeline/escenariosRecomiendan | Crecimiento de demanda y cierres | El costo sube con la demanda y la recomendación es factible | Pasa |
| TestApp/flujoCompleto | GUI de la carga a la exportación | 17 rutas en la tabla, 3 métodos, recomendación y archivos exportados | Pasa |
| TestApp/cambiarDemandaInvalidaElResultado | Cambiar el horizonte después de calcular | Se borra el resultado anterior y se recalcula con 14 días | Pasa |

## 5. Registro de errores encontrados y corregidos

| N.° | Módulo | Error | Corrección |
|---|---|---|---|
| 1 | `jacobi`, `gaussSeidel` | Llamar sin `x0`, `tol` o `maxIter` daba variable indefinida | Valores por defecto con `nargin` |
| 2 | `optimizarEscenarios` | Una función anidada sobrescribía la variable `nombres` y daba error de índice | Se pasó a subfunción |
| 3 | `panelEscenarios` | `text` sobre ejes categóricos fallaba | Posiciones numéricas con etiquetas en `YTick` |
| 4 | `panelEscenarios` | `compose` devolvía celda y la concatenación fallaba | Formato con comillas dobles (string) |
| 5 | `generarDatos` | Capacidades muy altas, saturación máxima de 22 % y escenarios sin interés | Capacidades entre 60 y 180 unidades por día |
| 6 | `volumenDemanda` | El horizonte [91, 97] medía 6 días y no 7 | Cada día ocupa [t - 0.5, t + 0.5] |
| 7 | CI | Fallo transitorio al instalar MATLAB en GitHub Actions | Se volvió a ejecutar y pasó |

## 6. Conclusión

Las 88 pruebas pasan en local y en GitHub Actions. Los tres métodos iterativos llegan a la misma solución que
`A\b` y el orden de rapidez Jacobi, Gauss-Seidel y SOR coincide con sus radios espectrales. La versión 1.0 no
tiene errores conocidos abiertos.
