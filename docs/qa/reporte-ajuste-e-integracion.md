# Reporte QA: datos, ajuste de demanda e integración

**Fecha de las mediciones:** 02/12/2026
**Entorno:** MATLAB R2026a en Windows 11, y GitHub Actions en Linux con la versión más reciente de MATLAB

Este reporte cubre la carga de datos, los mínimos cuadrados, la integración, el modelo de demanda y su panel. La red,
los métodos iterativos y el pipeline completo no forman parte de este documento.

## 1. Resumen

| Clase de prueba | Qué comprueba | Pruebas | Pasan | Fallan |
|---|---|---|---|---|
| `TestMinimosCuadrados` | Matriz de diseño, Cholesky y ajuste | 9 | 9 | 0 |
| `TestIntegracion` | Trapecio, Simpson y Romberg | 8 | 8 | 0 |
| `TestCargaDatos` | Generador y validación de los CSV | 9 | 9 | 0 |
| `TestModeloDemanda` | Ajuste por tienda y volumen del horizonte | 8 | 8 | 0 |
| `TestPanelDemanda` | Panel de demanda en una ventana de prueba | 6 | 6 | 0 |
| **Total de este reporte** | | **40** | **40** | **0** |

En todo el proyecto pasan 62 pruebas, ninguna falla y 12 están pendientes de implementar. Las 22 que no están en la
tabla pertenecen a `TestEstructura`, que solo verifica que los archivos existan.

Para repetir las pruebas se ejecuta `runtests('tests')` desde la carpeta raíz.

## 2. Verificación de mínimos cuadrados

Se generaron 90 días con coeficientes conocidos y un ruido de desviación 1, y se comparó con lo que recuperó el ajuste.

| Coeficiente | Valor real | Valor obtenido | Error |
|---|---|---|---|
| a0 | 50 | 49.8838 | 1.16e-01 |
| a1 | 0.8 | 0.8003 | 3.44e-04 |
| a2 | -0.004 | -0.0040 | 1.28e-05 |
| b1 | 6 | 6.1452 | 1.45e-01 |
| b2 | -3 | -2.9398 | 6.02e-02 |

El RMSE fue 0.9585, cercano al ruido de 1, y el R2 fue 0.9940.

| Comparación | Diferencia |
|---|---|
| Coeficientes contra `A\y` de MATLAB (máxima relativa) | 2.18e-14 |
| Cholesky, máximo de L*L' - M | 1.78e-15 |
| Cholesky, norma de M*x - b | 1.67e-16 |

Los errores de los coeficientes vienen del ruido de los datos y no del método, ya que el resultado coincide con el de
MATLAB hasta el nivel del redondeo.

## 3. Verificación de la integración

Se integró una curva de demanda en [0, 30] y se comparó con `integral` de MATLAB, que dio 1828.9134939622.

| Método | Configuración | Diferencia relativa |
|---|---|---|
| Trapecio | 300 subintervalos | 1.91e-06 |
| Simpson | 300 subintervalos | 9.70e-10 |
| Romberg | Tolerancia 1e-9 | 2.49e-16 |

El orden de convergencia medido fue 2 para el trapecio y 4 para Simpson. El detalle está en
[analisis-de-error.md](analisis-de-error.md).

## 4. Prueba con 20% de datos vacíos

Se ajustó la demanda con el archivo completo y con el de 20% de días sin registro, y se comparó el volumen de los días 91 a 97.

| Medida | Cambio en el volumen |
|---|---|
| Tienda con mayor cambio (T5) | 2.01% |
| Suma de las 8 tiendas | 0.065% |

La suma cambia menos porque las diferencias de unas tiendas se compensan con las de otras. Por eso se revisa también cada
tienda por separado.

## 5. Casos borde y manejo de errores

| Entrada inválida | Respuesta esperada | Resultado |
|---|---|---|
| Falta un archivo CSV | `datos:archivoNoEncontrado` | Pasa |
| Falta una columna | `datos:columnasFaltantes` | Pasa |
| Texto en una columna numérica | `datos:valorNoNumerico` | Pasa |
| Unidades negativas | `datos:valorNegativo` | Pasa |
| Ruta hacia un nodo que no existe | `datos:nodoDesconocido` | Pasa |
| Tipo de nodo desconocido | `datos:tipoInvalido` | Pasa |
| Menos registros que coeficientes | `numerics:pocosDatos` | Pasa |
| Modelo de demanda desconocido | `numerics:baseInvalida` | Pasa |
| Matriz no simétrica | `numerics:noSimetrica` | Pasa |
| Matriz no definida positiva | `numerics:noDefinidaPositiva` | Pasa |
| Simpson con n impar | `numerics:nImpar` | Pasa |
| n igual a cero o con decimales | `numerics:nInvalido` | Pasa |
| Horizonte al revés | `models:horizonteInvalido` | Pasa |
| CSV inválido cargado desde el panel | Aviso en pantalla y se conservan los datos anteriores | Pasa |
| CSV con muy pocos registros desde el panel | Aviso en pantalla y la ventana sigue abierta | Pasa |

## 6. Incidencias encontradas

| N.º | Incidencia | Severidad | Estado |
|---|---|---|---|
| 1 | El ejemplo del horizonte [91 97] medía 6 días y no 7, y daba alrededor de 14% menos volumen. Se corrigieron la ayuda y las pruebas a [90.5 97.5] y se agregó una prueba contra la suma diaria | Alta | Corregida |
| 2 | El generador escribía los días vacíos como el texto NaN y no como celdas vacías | Media | Corregida |
| 3 | Con 2 subintervalos por día, Simpson no llegaba a la tolerancia de 1e-6 de la prueba. El valor por defecto subió a 10 por día | Media | Corregida |
| 4 | La gráfica del panel mostraba avisos internos de MATLAB al usar `area` con leyenda. Se cambió por `fill` | Baja | Corregida |
| 5 | Si la curva cruza el cero, Romberg puede no llegar a la tolerancia. El panel lo avisa en la barra de estado | Media | Limitación conocida |
| 6 | En proyecciones de 30 días la curva de una tienda baja de cero. Se integra max(d, 0), pero esa proyección es poco confiable | Media | Limitación conocida |

## 7. Pendiente de comprobar

- El botón para elegir un CSV con la ventana del sistema se tiene que probar a mano, porque las pruebas automáticas cargan
  el archivo directamente.
- El panel se probó en una ventana de prueba y falta probarlo dentro de la ventana principal.
- No se ha probado con datos reales de ventas.
