/* =========================================================
TAREA FINAL - BASES DE DATOS SQL
CASO: SMART DESK

Alumno: Antonio Jesús Mesas Agapito
========================================================= */


/* =========================================================
CONFIGURACIÓN DEL CONTEXTO
========================================================= */

-- Seleccionar base de datos y esquema
USE DATABASE MASTER;
USE SCHEMA SMART_DESK;

-- Exploración inicial de las tablas
SELECT * FROM ACCOUNTS;
SELECT * FROM SALES;
SELECT * FROM FORECASTS;
SELECT * FROM TARGETS;


/* =========================================================
CONSULTAS
========================================================= */ 
/* ---------------------------------------------------------
Chequeos de integridad previos (no forman parte del informe)
Resultado esperado: 0 filas o 0 incidencias en cada comprobación.
--------------------------------------------------------- */
 
-- ACCOUNTS debe ser única por ACCOUNT; si no, cualquier JOIN con SALES duplica ventas
SELECT ACCOUNT, COUNT(*) AS n
FROM ACCOUNTS
GROUP BY ACCOUNT
HAVING COUNT(*) > 1;
 
-- TARGETS debe ser única por (YEAR, QUARTER_OF_YEAR)
SELECT YEAR, QUARTER_OF_YEAR, COUNT(*) AS n
FROM TARGETS
GROUP BY YEAR, QUARTER_OF_YEAR
HAVING COUNT(*) > 1;
 
-- Coherencia interna de SALES: TOTAL = MAINTENANCE + PARTS + PRODUCT + SUPPORT
SELECT COUNT(*) AS filas_incoherentes
FROM SALES
WHERE ABS(TOTAL - (MAINTENANCE + PARTS + PRODUCT + SUPPORT)) > 0.01;
 
-- Cuentas de SALES sin correspondencia en ACCOUNTS (afecta a Q2 y Q3)
SELECT DISTINCT s.ACCOUNT
FROM SALES s
LEFT JOIN ACCOUNTS a ON s.ACCOUNT = a.ACCOUNT
WHERE a.ACCOUNT IS NULL;
 
-- Nulos y rango temporal de SALES
SELECT MIN(DATE) AS fecha_min, MAX(DATE) AS fecha_max,
       COUNT(*) AS filas, COUNT_IF(PROFIT IS NULL) AS profit_nulo,
       COUNT_IF(TOTAL IS NULL) AS total_nulo
FROM SALES;



/* ---------------------------------------------------------
1. Análisis de Ventas y Beneficio por Categoría de Producto
--------------------------------------------------------- */
-- Se nos pide un desglose de la cuenta Adabs Entertainment en 2020 por categoría de producto, con las cuatro líneas
-- de ingreso (mantenimiento,producto,partes y soporte) , unidades de venta y beneficio generado. 
-- Columnas esperadas: Categoria, mantenimiento, producto, partes, soporte, total ventas y beneficio total.

SELECT CATEGORY AS Categoria, ROUND(SUM(MAINTENANCE),2) AS Mantenimiento, ROUND(SUM(PRODUCT),2)  AS Producto, 
ROUND(SUM(PARTS),2) AS Partes, ROUND(SUM(SUPPORT),2) AS Soporte, ROUND(SUM(TOTAL),2) AS Total_Ventas, 
SUM(UNITS_SOLD) AS Unidades_Vendidas, ROUND(SUM(PROFIT),2) AS Beneficio_Total
FROM SALES
WHERE ACCOUNT = 'Adabs Entertainment' AND YEAR=2020
GROUP BY CATEGORY
ORDER BY Total_Ventas DESC;

/* ---------------------------------------------------------
2. Comparación de Rendimiento por País en Regiones APAC y EMEA
--------------------------------------------------------- */
--Se nos pide comparar el rendimiento por país en dos regiones. Sin embargo, para evitar que los países con más registros por día tengan una sobrerrepresentación dividiremos la consulta
--en dos fases, en la fase 1 sumamos las ventas, unidades y beneficio por cada fecha, región y país, mientras que en la fase 2 calculamos los promedios diarios por Región y País

WITH ventas_diarias AS (
    -- FASE 1: Sumamos las ventas, unidades y beneficio por cada fecha, región y país
    SELECT s.DATE, a.REGION, a.COUNTRY, SUM(s.TOTAL) AS ingreso_dia, SUM(s.UNITS_SOLD) AS unidades_dia, SUM(s.PROFIT) AS beneficio_dia
    FROM SALES AS s JOIN ACCOUNTS AS a ON s.ACCOUNT = a.ACCOUNT
    WHERE a.REGION IN ('APAC', 'EMEA')       -- Filtramos solo las regiones requeridas
    GROUP BY s.DATE, a.REGION, a.COUNTRY     -- Por fecha,region y pais
)
-- FASE 2: Calculamos los promedios diarios por Región y País
SELECT REGION AS Region, COUNTRY AS Pais, ROUND(AVG(ingreso_dia), 2) AS Ingreso_Diario_Promedio,
    ROUND(AVG(unidades_dia), 2) AS Unidades_Vendidas_Diarias_Promedio,
    ROUND(AVG(beneficio_dia), 2) AS Beneficio_Diario_Promedio
FROM ventas_diarias
GROUP BY REGION, COUNTRY
ORDER BY REGION, Ingreso_Diario_Promedio DESC;




/* ---------------------------------------------------------
3. Análisis del Beneficio Total por Industria
Estudio de Clientes en Etapa de Compromiso
--------------------------------------------------------- */
-- Se nos pide identificar qué industrias han generado más beneficio históricamente entre las cuentas que
-- tienen oportunidades en Commit (cercanas al cierre) por más de 500.000 $ en 2022. Así vemos, dentro de
-- las cuentas con más probabilidad de cerrar algo próximamente, cuáles nos han dado más beneficio.
-- La subconsulta agrupa por cuenta antes de filtrar, porque una cuenta puede tener varias oportunidades.

SELECT A.INDUSTRY AS Industria, SUM(S.PROFIT) AS Beneficio_Total,
    CASE 
        WHEN SUM(S.PROFIT)>1000000 THEN 'Alto' 
        ELSE 'Normal' 
        END AS Clasificacion_del_Beneficio
FROM ACCOUNTS AS A JOIN SALES AS S ON A.ACCOUNT = S.ACCOUNT
WHERE S.ACCOUNT IN (SELECT ACCOUNT FROM FORECASTS WHERE YEAR=2022 AND PREDICTION_CATEGORY='Commit' GROUP BY ACCOUNT
        HAVING SUM(FORECAST) > 500000)
GROUP BY 1
ORDER BY Beneficio_Total DESC;


/* ---------------------------------------------------------
4. Análisis Trimestral Real vs Target (2019–2021)
--------------------------------------------------------- */
--Se nos pide comprobar si se han alcanzado los objetivos comparando los resultados reales con TARGETS,
-- por año y trimestre. Primero calculamos las ventas trimestrales y después cruzamos con los objetivos;
-- si cruzáramos fila a fila, el objetivo trimestral se repetiría en cada registro diario y la suma
-- daría objetivos absurdos. Variación = Real - Objetivo (positiva = objetivo superado).

WITH ventas_trimestre AS (
    SELECT YEAR, QUARTER, ROUND(SUM(TOTAL),2)  AS Ventas_Reales_Totales, ROUND(SUM(PROFIT),2) AS Beneficio_Real_Total
    FROM SALES
    WHERE YEAR IN (2019, 2020, 2021)
    GROUP BY YEAR, QUARTER
)
SELECT v.YEAR AS Year, t.QUARTER_OF_YEAR, v.Ventas_Reales_Totales,v.Beneficio_Real_Total,t.TARGET_TOTAL AS Ventas_Objetivo,
t.TARGET_PROFIT AS Beneficio_Objetivo,
ROUND(v.Ventas_Reales_Totales  - t.TARGET_TOTAL,2) AS Variacion_Ventas,
ROUND(v.Beneficio_Real_Total - t.TARGET_PROFIT,2) AS Variacion_Beneficio,
ROUND((v.Ventas_Reales_Totales  / NULLIF(t.TARGET_TOTAL, 0)  - 1) * 100, 2) AS Variacion_Ventas_Pct,
ROUND((v.Beneficio_Real_Total / NULLIF(t.TARGET_PROFIT, 0) - 1) * 100, 2) AS Variacion_Beneficio_Pct,
ROUND(v.Beneficio_Real_Total / NULLIF(v.Ventas_Reales_Totales, 0) * 100, 2) AS Margen_Real_Pct
FROM ventas_trimestre AS v
JOIN TARGETS AS t ON  v.YEAR    = t.YEAR AND v.QUARTER = t.QUARTER_OF_YEAR
ORDER BY v.YEAR, t.QUARTER_OF_YEAR;


/* =========================================================
CASO PRÁCTICO:  Efecto de Cierre de Mes y Trimestre 
========================================================= */

/* ---------------------------------------------------------
1. ¿Aumentan las ventas y el beneficio durante los últimos días de cada mes y
trimestre en comparación con el resto del periodo? Si existe ese aumento, ¿se debe a un mayor volumen
de unidades vendidas o a descuentos que disminuyen el margen? ¿El comportamiento es homogéneo entre regiones?
--------------------------------------------------------- */



/* ---------------------------------------------------------
2. Análisis Exploratorio
--------------------------------------------------------- */

-- Consultas exploratorias para entender los datos

-- Consulta A: cuentas activas por trimestre. Calculamos primero cuántas cuentas compran cada día y
-- después, por trimestre, el mínimo y el máximo diario: si coinciden, las cuentas activas son las mismas
-- todos los días del trimestre.

WITH diario AS (
    SELECT YEAR, QUARTER, DATE,
           COUNT(DISTINCT ACCOUNT) AS cuentas,
           COUNT(*)                AS registros,
           SUM(TOTAL)              AS ingreso
    FROM SALES
    GROUP BY YEAR, QUARTER, DATE
)
SELECT YEAR, QUARTER AS TRIM,
       COUNT(*)                 AS dias_activos,
       MIN(cuentas)             AS cuentas_min_dia,
       MAX(cuentas)             AS cuentas_max_dia,
       ROUND(AVG(registros), 1) AS registros_por_dia,
       ROUND(AVG(ingreso), 0)   AS ingreso_diario_promedio
FROM diario
GROUP BY YEAR, QUARTER
ORDER BY YEAR, QUARTER;


--Consulta B: Perfil intra-mes. Ingreso medio por registro en cada día del mes e ingreso diario medio (del 1 al 31), para detectar
-- si existe un patrón de acumulación de ventas hacia las fechas de cierre. 
-- Se usan medias y no sumas porque los días 29, 30 y 31 no existen en todos los meses.
SELECT DAY(DATE) AS dia_del_mes, COUNT(*) AS registros, ROUND(AVG(TOTAL)) AS ingreso_medio_registro, ROUND(SUM(TOTAL) / COUNT(DISTINCT DATE)) AS ingreso_medio_diario
FROM SALES
GROUP BY 1
ORDER BY 1;



/* ---------------------------------------------------------
3. Respuesta a la Pregunta de Negocio (SQL)
--------------------------------------------------------- */

-- Ventana de cierre: DATEDIFF('day', DATE, LAST_DAY(DATE)) < 5 marca los cinco últimos días naturales de
-- cada mes. Se usan 5 días porque la Consulta B muestra que el escalón empieza el día 27, la consulta 3.3.1.b
-- repite el cálculo con los 7 días que propone el enunciado.
 

-- 3.3.1 Cierre de mes (últimos 5 días) vs resto: ingreso diario, registros, unidades, precio y margen..
-- Objetivo: determinar si el repunte es de VOLUMEN (unidades) o de PRECIO/MARGEN (descuentos).

WITH diario AS (
    SELECT DATE,
           IFF(DATEDIFF('day', DATE, LAST_DAY(DATE)) < 5, 'Cierre_5d', 'Resto') AS periodo,
           SUM(TOTAL) AS ingreso, SUM(PROFIT) AS beneficio, SUM(UNITS_SOLD) AS unidades, COUNT(*) AS registros
    FROM SALES
    GROUP BY DATE
)
SELECT periodo, COUNT(*) AS dias, 
    ROUND(AVG(ingreso)) AS ingreso_medio_diario,
    ROUND(AVG(registros), 2) AS registros_por_dia, 
    ROUND(AVG(ingreso / registros)) AS ingreso_por_registro,
    ROUND(AVG(unidades / registros), 2) AS unidades_por_registro,
    ROUND(SUM(ingreso) / SUM(unidades), 1) AS ingreso_por_unidad,
    ROUND(SUM(beneficio) / SUM(ingreso) * 100, 2) AS margen_pct,
    ROUND(SUM(ingreso) * 100 / SUM(SUM(ingreso)) OVER (), 2) AS pct_ingreso_total
FROM diario
GROUP BY periodo
ORDER BY periodo;


-- 3.3.1.b Misma comparación con la ventana de 7 días que propone el enunciado.
WITH diario AS (
    SELECT DATE,
           IFF(DATEDIFF('day', DATE, LAST_DAY(DATE)) < 7, 'Cierre_7d', 'Resto') AS periodo,
           SUM(TOTAL) AS ingreso, SUM(PROFIT) AS beneficio, SUM(UNITS_SOLD) AS unidades, COUNT(*) AS registros
    FROM SALES
    GROUP BY DATE
)
SELECT periodo, COUNT(*) AS dias,
       ROUND(AVG(ingreso / registros)) AS ingreso_por_registro,
       ROUND(AVG(unidades / registros), 2) AS unidades_por_registro,
       ROUND(SUM(beneficio) / SUM(ingreso) * 100, 2) AS margen_pct
FROM diario
GROUP BY periodo
ORDER BY periodo;

-- 3.3.2 Cierre de Trimestre vs Meses Ordinarios 
-- Se compara el ingreso diario sin normalizar. Es correcto porque cada trimestre tiene un mes de cierre
-- y dos ordinarios, y dentro del trimestre las cuentas activas son las mismas (Consulta A), así que
-- ambos tipos de mes tienen los mismos clientes.

WITH diario AS (
    SELECT DATE,
        IFF(MONTH(DATE) % 3 = 0, 'Mes Cierre Trimestre', 'Mes Ordinario') AS tipo_mes,
        IFF(DATEDIFF('day', DATE, LAST_DAY(DATE)) < 5, 'Cierre (5d)', 'Resto') AS ventana,
        SUM(TOTAL) AS ingreso_diario
    FROM SALES
    GROUP BY DATE
)
SELECT tipo_mes AS "Tipo de Mes", ventana AS "Ventana Cierre",
    COUNT(DISTINCT DATE) AS "Nº Días", ROUND(AVG(ingreso_diario), 2) AS "Ingreso Diario Promedio ($)"
FROM diario
GROUP BY tipo_mes, ventana
ORDER BY tipo_mes, ventana;

-- 3.3.3 Segmentación por Región: ingreso medio por registro y margen, cierre vs resto.

SELECT 
    a.REGION AS "Región",
    IFF(DATEDIFF('day', s.DATE, LAST_DAY(s.DATE)) < 5, 'Cierre', 'Resto') AS "Período",
    ROUND(AVG(s.TOTAL), 2) AS "Ingreso Medio / Registro ($)",
    ROUND(SUM(s.PROFIT) / SUM(s.TOTAL) * 100, 2) AS "Margen (%)"
FROM SALES s JOIN ACCOUNTS a ON s.ACCOUNT = a.ACCOUNT
GROUP BY a.REGION, 2
ORDER BY a.REGION, "Período";


/* ---------------------------------------------------------
4. Reflexión y Sugerencia de Estrategias
(ESTA PARTE SE DESARROLLA ÚNICAMENTE EN EL PDF)
--------------------------------------------------------- */