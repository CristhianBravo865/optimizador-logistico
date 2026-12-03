# I. Planteamiento del problema y justificación

## 1.1 Contexto

Una empresa que distribuye productos desde sus almacenes hacia varias tiendas tiene que decidir
cuánto enviar y por qué rutas. Cada ruta tiene una distancia, una capacidad y un costo por unidad,
así que una mala planificación satura algunas rutas mientras otras quedan casi sin uso.

## 1.2 Planteamiento del problema

Para planificar esos envíos hay tres dificultades.

1. **Los datos de demanda son incompletos.** Las ventas se registran día por día, tienen variaciones
   al azar y hay días sin registro. Con esos datos sueltos no se puede calcular directamente la
   demanda de los días siguientes.
2. **Se necesita un volumen y no un valor diario.** Para planificar la semana interesa el total de
   unidades que pedirá cada tienda, es decir, la demanda acumulada en ese periodo.
3. **Las rutas dependen unas de otras.** Lo que se envía por una ruta cambia lo que pasa por las
   demás. Al plantear la conservación del flujo en cada nodo se obtiene un sistema de ecuaciones
   lineales que crece con el tamaño de la red.

**Pregunta del proyecto.** ¿Cómo combinar mínimos cuadrados, integración numérica y métodos iterativos
en un software que estime la demanda a partir de registros incompletos, calcule el volumen a
transportar y lo reparta en la red para comparar escenarios según su costo y la saturación de sus rutas?

## 1.3 Justificación

**Por qué métodos numéricos.** Cada etapa responde a una de las dificultades anteriores.

| Dificultad | Método | Qué aporta |
|---|---|---|
| Registros con ruido y vacíos | Mínimos cuadrados | Una curva de demanda por tienda, usando solo los días que sí tienen dato |
| Volumen de un periodo | Integración numérica | El total de unidades a partir de la curva ajustada |
| Rutas que dependen entre sí | Sistemas iterativos | El flujo de cada ruta sin tener que factorizar la matriz |

**Por qué mínimos cuadrados y no interpolación.** Una interpolación pasa por todos los puntos, por lo
que también copiaría el ruido de los registros. El ajuste busca la tendencia general y no necesita
rellenar antes los días faltantes.

**Por qué integrar numéricamente.** La curva ajustada por sí sola se podría integrar a mano. Sin embargo,
el programa usa `max(d(t), 0)`, porque no existe una demanda negativa, y habría que buscar en qué días
la curva cruza el cero. La integración numérica trata todos los casos de la misma forma y permite
cambiar el modelo de demanda sin volver a deducir una fórmula.

**Por qué programar los métodos desde cero.** Permite conocer qué hace cada paso, controlar la
tolerancia y medir el error. Las funciones de MATLAB que resuelven lo mismo se usan solo en las
pruebas, para comparar los resultados.

## 1.4 Alcance y limitaciones

- Se trabaja con un conjunto de datos **sintético** y reproducible, con 2 almacenes, 8 tiendas, 17 rutas
  y 90 días de historia. De sus 720 registros, 144 (20%) están vacíos a propósito. Al conocer los
  coeficientes con los que se generaron los datos, se puede medir el error real del ajuste.
- El modelo de demanda incluye una tendencia y un ciclo semanal. No considera feriados, promociones
  ni cambios bruscos.
- La proyección es confiable para periodos cortos, como la semana siguiente. En una proyección de 30
  días, la curva de una de las tiendas llegó a valores negativos.
- El reparto del flujo usa un modelo de potenciales. La solución respeta la conservación en los nodos,
  pero no es el óptimo exacto de un problema de programación lineal. La optimización consiste en
  comparar escenarios y elegir el de menor costo entre los evaluados.
