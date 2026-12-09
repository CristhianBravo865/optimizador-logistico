# VI. Arquitectura y cronograma

## 6.1 Diagrama de flujo del proceso

```
 demanda_historica.csv        nodos.csv + rutas.csv
          │                            │
          ▼                            ▼
   cargarDatos (validación)     Red (conductancias)
          │                            │
          ▼                            │
 [1] MÍNIMOS CUADRADOS                 │
   matrizDiseno → Cholesky             │
   → d_i(t), RMSE, R²                  │
          │                            │
          ▼                            │
 [2] INTEGRACIÓN                       │
   trapecio / Simpson / Romberg        │
   → volumen D_i del horizonte ───────►┤
                                       ▼
                         laplaciana reducida L, fuentes s
                                       │
                                       ▼
                         [3] SISTEMA ITERATIVO  L p = s
                           Jacobi / Gauss-Seidel / SOR
                                       │
                                       ▼
                     flujos, saturación y costo por ruta
                                       │
                                       ▼
                 optimizarEscenarios → recomendación
                                       │
                                       ▼
                    GUI (3 pestañas) y exportación CSV/PNG
```

## 6.2 Diagrama de módulos

| Paquete | Archivos | Responsabilidad |
|---|---|---|
| `+numerics` | `matrizDiseno`, `cholesky`, `minimosCuadrados`, `trapecio`, `simpson`, `romberg`, `jacobi`, `gaussSeidel`, `sor`, `omegaOptimo`, `matrizIteracion`, `radioEspectral` | Algoritmos numéricos puros, sin interfaz ni archivos. |
| `+models` | `modeloDemanda`, `volumenDemanda`, `Red`, `optimizarEscenarios` | Modelo del problema: demanda, red logística y escenarios. |
| `+datos` | `cargarDatos`, `exportarResultados` | Lectura y validación de CSV, escritura de resultados. |
| `+ui` | `App`, `panelDemanda`, `panelRed`, `panelEscenarios` | Interfaz gráfica con `uifigure` en código. |
| raíz `src` | `ejecutarPipeline` | Une las tres etapas y mide sus tiempos. |
| `tests` | 10 clases de prueba | Validación con `matlab.unittest`. |

Las dependencias van en un solo sentido: `ui → pipeline → models → numerics`. Los métodos numéricos no
conocen la red ni la interfaz, por eso se pueden probar por separado.

## 6.3 Cronograma

| Etapa | Fechas | Entregable |
|---|---|---|
| Arquitectura, repositorio y perfil | 26/11 - 27/11 | Perfil del proyecto |
| Mínimos cuadrados e integración | 28/11 - 30/11 | Módulos `+numerics` de ajuste e integración con pruebas |
| Carga de datos, modelo de demanda y panel | 30/11 - 02/12 | Beta de la demanda |
| Análisis de error y reporte QA | 02/12 | Reporte QA |
| Métodos iterativos y modelo de red | 03/12 - 08/12 | `jacobi`, `gaussSeidel`, `sor`, `Red` con pruebas |
| Pipeline, escenarios, GUI completa | 08/12 | Versión 1.0 |
| Paper IEEE, diapositivas y entrega | 08/12 | Paper, presentación y declaración de IA |
