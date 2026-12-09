# II. Objetivos

## 2.1 Objetivo general

Desarrollar en MATLAB un software que estime la demanda de una red de distribución a partir de registros
incompletos, calcule el volumen a transportar en un horizonte y lo reparta por las rutas de la red, combinando
mínimos cuadrados, integración numérica y métodos iterativos para sistemas lineales, con el fin de comparar
escenarios según su costo de transporte y la saturación de sus rutas.

## 2.2 Objetivos específicos

1. Ajustar la demanda diaria de cada punto de venta con un modelo de tendencia y ciclo semanal por
   **mínimos cuadrados**, resolviendo las ecuaciones normales con una factorización de Cholesky propia, y medir
   la calidad del ajuste con RMSE y R².
2. Calcular el volumen de demanda de un horizonte con **integración numérica** (trapecio compuesto, Simpson
   compuesto y Romberg) y comparar su error y su costo en evaluaciones.
3. Plantear la conservación del flujo en la red como un sistema lineal `L p = s` con una laplaciana ponderada
   reducida, simétrica y definida positiva.
4. Resolver ese sistema con **Jacobi, Gauss-Seidel y SOR**, comparar el número de iteraciones y el radio
   espectral de cada método y encontrar el factor de relajación óptimo.
5. Obtener los flujos, la saturación y el costo de cada ruta, y evaluar escenarios de crecimiento de demanda,
   ampliación de capacidad y cierre de rutas.
6. Integrar todo en una interfaz gráfica y validar cada módulo con pruebas automáticas.
