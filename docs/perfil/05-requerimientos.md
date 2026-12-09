# V. Requerimientos del software

## 5.1 Requerimientos funcionales

| Código | Requerimiento |
|---|---|
| RF-01 | Cargar la demanda histórica, los nodos y las rutas desde archivos CSV y validar columnas, tipos y nodos inexistentes. |
| RF-02 | Aceptar días sin registro en la demanda (celdas vacías) sin detener el cálculo. |
| RF-03 | Ajustar la demanda de cada punto de venta por mínimos cuadrados con tres bases: lineal, cuadrática y cuadrática con ciclo semanal. |
| RF-04 | Mostrar RMSE, R² y la curva ajustada junto a los datos. |
| RF-05 | Integrar la demanda en un horizonte elegido con trapecio, Simpson o Romberg. |
| RF-06 | Armar la laplaciana reducida de la red y el vector de fuentes. |
| RF-07 | Resolver el sistema con Jacobi, Gauss-Seidel o SOR y mostrar la curva de convergencia de los tres. |
| RF-08 | Calcular el factor de relajación óptimo y el radio espectral de cada método. |
| RF-09 | Mostrar la red con el flujo y la saturación de cada ruta, y el costo diario y del horizonte. |
| RF-10 | Evaluar escenarios de crecimiento de demanda, ampliación de una ruta y cierre de rutas, y recomendar el de menor costo factible. |
| RF-11 | Exportar resultados a CSV y gráficas a PNG. |

## 5.2 Requerimientos no funcionales

| Código | Requerimiento |
|---|---|
| RNF-01 | MATLAB R2026a sin toolboxes adicionales. |
| RNF-02 | Los métodos numéricos se programan desde cero; en `src/` no se usan `\`, `polyfit`, `integral` ni `pcg`. |
| RNF-03 | El cálculo completo de la red de ejemplo tarda menos de 1 segundo. |
| RNF-04 | Cada función documenta entradas, salidas y complejidad. |
| RNF-05 | Pruebas automáticas con `matlab.unittest` que corren en GitHub Actions en cada PR. |
| RNF-06 | La interfaz no se cierra ante datos inválidos; muestra un mensaje y conserva el último resultado válido. |
| RNF-07 | Código en español, con control de versiones por ramas y commits convencionales. |
