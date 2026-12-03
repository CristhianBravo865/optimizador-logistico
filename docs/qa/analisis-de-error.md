# Análisis de error: demanda e integración

Los valores se obtuvieron con `docs/qa/analisisError.m` y el dataset sintético de semilla 2026. Para repetirlos,
desde la carpeta raíz del repositorio:

```matlab
addpath('src', 'data', 'docs/qa'); r = analisisError();
```

Las tablas completas están en `resultados/` y las gráficas en `figuras/`.

## 1. Error de la integración

El error se mide contra la integral exacta de la curva ajustada, calculada con su antiderivada. Por eso muestra
solo el error del método de integración y no el error del ajuste.

![Convergencia de los métodos de integración](figuras/convergencia_integracion.png)

### Curva suave (tienda T2, 10 días)

| Subintervalos | Error del trapecio | Orden | Error de Simpson | Orden |
|---|---|---|---|---|
| 10 | 8.56e-01 | | 5.03e-02 | |
| 20 | 2.12e-01 | 2.01 | 2.92e-03 | 4.11 |
| 40 | 5.28e-02 | 2.00 | 1.79e-04 | 4.03 |
| 80 | 1.32e-02 | 2.00 | 1.11e-05 | 4.01 |
| 160 | 3.30e-03 | 2.00 | 6.96e-07 | 4.00 |

Se confirma el orden 2 del trapecio y el orden 4 de Simpson. Romberg llegó a un error de 1.99e-09 con 65
evaluaciones, mientras que Simpson necesitó 641 para llegar a 2.72e-09. Con muy pocas evaluaciones Romberg todavía
no ayuda, porque con 3 puntos su error fue de 47.1.

### Una semana completa (tienda T2, 7 días)

Simpson dio un error de 4.55e-13 con solo 10 subintervalos, que ya es error de redondeo. Esto pasa porque Simpson es
exacto para la parte cuadrática y el ciclo semanal se cancela en un periodo completo. Es un caso favorable de este
modelo, y no significa que Simpson siempre sea exacto. Por esa razón el orden se midió con 10 días.

### Curva que cruza el cero (tienda T1, 30 días)

| Subintervalos | Error del trapecio | Error de Simpson |
|---|---|---|
| 80 | 5.72e-02 | 6.33e-02 |
| 320 | 6.66e-04 | 7.02e-03 |
| 640 | 1.65e-04 | 2.42e-06 |
| 1280 | 1.30e-05 | 7.22e-05 |

La demanda se corta en cero y eso forma una esquina. Los errores bajan de manera irregular, y el de Simpson incluso
sube al pasar de 640 a 1280 subintervalos. En este caso un método de mayor orden no garantiza un mejor resultado.

## 2. Error según el modelo de demanda

Cada modelo se ajustó con los días 1 a 76 y se probó con los 14 días siguientes, que no se usaron en el ajuste.

![RMSE de cada modelo](figuras/rmse_modelos.png)

| Modelo | RMSE en el ajuste | R2 promedio | RMSE en los 14 días siguientes |
|---|---|---|---|
| Lineal | 4.80 | 0.453 | 6.26 |
| Cuadrático | 4.64 | 0.497 | 5.77 |
| Cuadrático + ciclo semanal | 2.77 | 0.763 | 3.89 |

El modelo con ciclo semanal fue el mejor en los dos casos. Su error en el ajuste es cercano a 3 unidades, que es el
ruido con el que se generaron los datos. El error sube en los días no usados, como es normal al proyectar. Este
resultado favorece al modelo porque los datos sintéticos se crearon con esa misma forma, y con ventas reales
habría que volver a compararlos.

## 3. Efecto de los días vacíos

Para cada porcentaje se borraron registros al azar 20 veces y se calculó el volumen de la semana siguiente (días 91 a 97).
El error compara con el volumen que dan los coeficientes reales, sumando las diferencias de las 8 tiendas.

![Efecto de los días vacíos](figuras/efecto_vacios.png)

| Días sin registro | Error promedio | Peor caso |
|---|---|---|
| 0% | 1.65% | 1.65% |
| 20% | 1.67% | 2.25% |
| 40% | 2.00% | 2.85% |
| 50% | 2.30% | 5.85% |

Con 20% de vacíos el error promedio casi no cambia respecto a tener todos los datos. Con 50% el promedio sigue bajo,
pero el peor caso sube a 5.85%. Aun con todos los registros queda un error de 1.65%, que viene del ruido.

## 4. Qué error pesa más

En la semana siguiente, el error por el ruido y los vacíos es de alrededor de 1.7% del volumen, mientras que el de
integración con Simpson está al nivel del redondeo. Para mejorar el resultado conviene tener más y mejores registros,
porque aumentar los subintervalos ya no cambia nada.

## 5. Limitaciones

- El dataset es sintético y se usó una sola semilla para generarlo.
- Los vacíos se distribuyen al azar. No se probaron varios días seguidos sin registro.
- Estos resultados no incluyen el error del sistema lineal de la red.
