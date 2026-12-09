# III. Marco teórico: ajuste de la demanda e integración

## 3.1 Mínimos cuadrados

### Modelo de demanda

La demanda de cada tienda se aproxima con una tendencia cuadrática y un ciclo semanal, donde $t$ es el
día y $d(t)$ está en unidades por día.

$$d(t) = a_0 + a_1 t + a_2 t^2 + b_1 \sin\left(\frac{2\pi t}{7}\right) + b_2 \cos\left(\frac{2\pi t}{7}\right)$$

El modelo es **lineal en sus coeficientes** aunque tenga senos y cosenos, y por eso se puede resolver con
mínimos cuadrados lineales [1]. También se pueden usar las bases lineal y cuadrática para comparar.

### Ecuaciones normales

Con $m$ registros y $k$ coeficientes se forma la matriz de diseño $A$ de tamaño $m \times k$, con una fila
por día y una columna por término. Se busca el vector $c$ que minimiza la suma de los cuadrados de los
residuos.

$$\min_c \; \lVert y - A c \rVert_2^2 \quad \Rightarrow \quad A^T A \, c = A^T y$$

Los días sin registro no generan ninguna fila en $A$. Se necesita $m \ge k$ y que las columnas de $A$ sean
linealmente independientes.

### Escalado de las columnas

Las columnas de $A$ tienen tamaños muy distintos, por ejemplo 1 y $t^2 = 8100$ en el día 90. Esto empeora el
condicionamiento, así que cada columna se divide entre su norma $s_j$ antes de formar el sistema, y al final se
recupera $c_j = \hat{c}_j / s_j$.

| Matriz normal (90 días, base con ciclo semanal) | Número de condición |
|---|---|
| Sin escalar | 1.275e+08 |
| Con columnas escaladas | 2.969e+02 |

### Factorización de Cholesky

La matriz $M = A^T A$ es simétrica y definida positiva cuando las columnas de $A$ son independientes, y entonces
se puede escribir como $M = L L^T$, con $L$ triangular inferior [1], [2].

$$L_{jj} = \sqrt{M_{jj} - \sum_{p=1}^{j-1} L_{jp}^2} \qquad
L_{ij} = \frac{1}{L_{jj}} \left( M_{ij} - \sum_{p=1}^{j-1} L_{ip} L_{jp} \right), \quad i > j$$

Después se resuelven dos sistemas triangulares, $L z = b$ hacia adelante y $L^T x = z$ hacia atrás. La
factorización requiere del orden de $k^3/3$ operaciones. Si aparece un pivote menor o igual a cero, la matriz no es
definida positiva y el programa muestra un error.

### Calidad del ajuste

$$RMSE = \sqrt{\frac{1}{m} \sum_{i=1}^{m} (y_i - \hat{y}_i)^2} \qquad
R^2 = 1 - \frac{\sum (y_i - \hat{y}_i)^2}{\sum (y_i - \bar{y})^2}$$

El RMSE indica el error típico en unidades por día y $R^2$ la parte de la variación que explica el modelo.

## 3.2 Integración numérica

El volumen que necesita la tienda $i$ en el periodo $[T_0, T_1]$ es el área bajo su curva de demanda.

$$D_i = \int_{T_0}^{T_1} \max(d_i(t), 0) \, dt$$

En las reglas siguientes, $h = (b - a)/n$ y $x_j = a + j h$.

### Trapecio compuesto

$$I \approx h \left[ \frac{f(x_0) + f(x_n)}{2} + \sum_{j=1}^{n-1} f(x_j) \right]$$

Su error global es $O(h^2)$, es decir, al reducir $h$ a la mitad el error baja aproximadamente 4 veces [1].

### Simpson 1/3 compuesto

$$I \approx \frac{h}{3} \left[ f(x_0) + 4 \sum_{j \, impar} f(x_j) + 2 \sum_{j \, par} f(x_j) + f(x_n) \right]$$

En la suma par solo entran los puntos interiores. Necesita un número par de subintervalos y su error global es
$O(h^4)$, por lo que al reducir $h$ a la mitad el error baja aproximadamente 16 veces [1], [2]. Es el método que usa el
programa por defecto, con 10 subintervalos por día.

### Romberg

Parte del trapecio con 1, 2, 4, 8... subintervalos y combina los resultados con la extrapolación de Richardson [3].

$$R_{k,j} = R_{k,j-1} + \frac{R_{k,j-1} - R_{k-1,j-1}}{4^{j-1} - 1}$$

Se detiene cuando $|R_{k,k} - R_{k-1,k-1}|$ es menor que la tolerancia. Cada nivel reutiliza los puntos ya evaluados.

### Comprobación de los órdenes de error

Errores obtenidos con las funciones del proyecto para la integral de $e^x$ en $[0, 1]$, cuyo valor exacto es $e - 1$.

| n | Error del trapecio | Error de Simpson |
|---|---|---|
| 8 | 2.237e-03 | 2.326e-06 |
| 16 | 5.593e-04 | 1.456e-07 |
| 32 | 1.398e-04 | 9.103e-09 |
| 64 | 3.496e-05 | 5.690e-10 |

Los errores bajan unas 4 veces con el trapecio y unas 16 veces con Simpson, como indica la teoría. En la integral
de $\sin(x)$ en $[0, \pi]$, con una meta de error de 1e-10, Romberg usó 65 evaluaciones. Simpson, duplicando $n$,
necesitó 513.

### Límite de estos órdenes

Los órdenes anteriores suponen que la función es suave. Cuando la curva ajustada cruza el cero, $\max(d(t), 0)$ tiene una
esquina y Simpson y Romberg convergen más lento. Por eso conviene proyectar periodos cortos.

## 3.3 Conexión entre las dos etapas

1. `models.modeloDemanda` ajusta una curva por tienda con mínimos cuadrados.
2. `models.volumenDemanda` integra cada curva y entrega el volumen $D_i$.
3. Esos volúmenes son los datos de entrada del sistema lineal de la red.

## Referencias

[1] R. L. Burden, J. D. Faires y A. M. Burden, *Numerical Analysis*, 10th ed. Boston, MA, USA: Cengage Learning, 2016.

[2] S. C. Chapra y R. P. Canale, *Métodos numéricos para ingenieros*, 7.a ed. Ciudad de México, México: McGraw-Hill, 2015.

[3] J. H. Mathews y K. D. Fink, *Métodos numéricos con MATLAB*, 3.a ed. Madrid, España: Prentice Hall, 2000.
