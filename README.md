# Smart Desk: análisis de ventas, objetivos y efecto cierre con SQL

Proyecto de análisis de datos con SQL (Snowflake) sobre las ventas de **Smart Desk**, una empresa ficticia del caso de estudio de la asignatura (mobiliario de oficina y soluciones ergonómicas con presencia internacional). Lo realicé como tarea final de la asignatura de Bases de Datos SQL del Máster en Big Data, Data Science e IA (UCM).

El objetivo es transformar transacciones diarias en decisiones de negocio: medir la rentabilidad por categoría, país e industria, contrastar los resultados reales con los objetivos de la empresa y estudiar si las ventas se aceleran al cierre de mes y de trimestre.

## Datos

El análisis se basa en cuatro tablas:

| Tabla | Contenido |
|---|---|
| `SALES` | Actividad diaria: ingresos por línea (mantenimiento, producto, partes, soporte), unidades vendidas y beneficio |
| `ACCOUNTS` | Perfil del cliente: región, país e industria |
| `FORECASTS` | Previsiones de oportunidades por cuenta y categoría de predicción |
| `TARGETS` | Objetivos trimestrales de ventas y beneficio |

Las ventas tienen granularidad diaria y los objetivos son trimestrales, así que las ventas se agregan por año y trimestre antes de compararlas.

> Los datos pertenecen al material de la asignatura y no se incluyen en este repositorio.

## Preguntas de negocio y resultados principales

**1. Rentabilidad por categoría (Adabs Entertainment, 2020).** Con ventas de 3,94 M$ y un beneficio de 1,36 M$ (margen del 34,6 %), Electronics rinde más que Chairs (36 % de margen frente a 33 %) con prácticamente las mismas unidades. Coincide con que solo Electronics incluye soporte, aunque los datos no permiten confirmar que sea la causa. Recomendación: ofrecer contratos de soporte para Chairs.

**2. Rendimiento por país en APAC y EMEA.** Para evitar que los países con más registros pesen más, las ventas se suman primero por fecha, región y país y después se promedian (consulta en dos fases con CTE). Francia lidera EMEA y Singapur lidera APAC; Suecia, Italia y Japón facturan por día bastante menos que los líderes de su región y conviene analizar por qué antes de invertir en ellos.

**3. Industrias con oportunidades en fase Commit (2022).** Entre las cuentas con más de 500.000 $ de previsión en Commit, Consulting, Retail, Technology y Healthcare superan 1 M$ de beneficio histórico; Hospitality, Law y Finance quedan por debajo. Se propone priorizar el cierre de las primeras y trabajar la venta cruzada en las segundas.

**4. Real frente a objetivo (2019-2021).** Las ventas pasan de un −3,96 % frente al objetivo en 2019 a +2,32 % en 2020 y +10,17 % en 2021. Los objetivos crecieron menos que las ventas, y el objetivo de beneficio parece calculado con el margen ya obtenido, por lo que no sirve para medir la rentabilidad.

## Caso práctico: efecto de cierre de mes y trimestre

Pregunta: ¿aumentan las ventas en los últimos días de cada mes y trimestre? ¿Se debe a más volumen o a descuentos? ¿Es igual en todas las regiones?

- **Comprobación previa:** el número de cuentas activas cambia entre trimestres pero es constante dentro de cada trimestre, así que las comparaciones se hacen dentro del mismo mes o trimestre.
- **Cierre de mes:** en los últimos 5 días el ingreso diario es de 237.422 $ frente a 203.344 $ (+16,8 %), con el mismo número de registros por día. La subida viene de pedidos de más unidades, no de más pedidos.
- **Sin descuentos:** el ingreso por unidad (483 $ frente a 485 $) y el margen (34,9 % frente a 35,0 %) son prácticamente iguales.
- **Cierre de trimestre:** los últimos 5 días de marzo, junio, septiembre y diciembre son el periodo más fuerte, un 28 % por encima de un día normal de un mes ordinario.
- **Homogéneo por región:** el aumento del ingreso por registro va del +15,9 % (EMEA) al +19,0 % (LATAM).
- **Impacto estimado:** unos 6,1 M$ de ingreso adicional en tres años, una cifra orientativa porque parte de esas compras puede ser un adelanto del mes siguiente.

Recomendaciones: reforzar soporte, logística y stock en los cierres, incentivar el adelanto de pedidos y vigilar el margen como alerta de descuentos de última hora.

## Técnicas de SQL utilizadas

- CTE para agregar en varias fases y evitar sobrerrepresentación
- `JOIN` entre ventas y cuentas, y subconsultas con `GROUP BY` y `HAVING`
- `CASE` para clasificar el beneficio
- Funciones de fecha (`DATEDIFF`, `LAST_DAY`) para definir la ventana de cierre
- Funciones de ventana (`SUM() OVER ()`) para calcular porcentajes sobre el total
- `NULLIF` para evitar divisiones por cero
- Chequeos de integridad previos (unicidad de claves, coherencia de totales, cuentas sin correspondencia, nulos y rango de fechas)
- Comprobación de robustez: la ventana de 5 días se contrasta con la de 7 días

## Contenido del repositorio

- `README.md`: este documento
- `informe_smart_desk.pdf`: informe completo con consultas, tablas de resultados y gráficos
- `smart_desk_consultas.sql`: todas las consultas, separadas por secciones (chequeos de integridad, las cuatro preguntas y el caso práctico)

## Autor

Antonio Jesús Mesas Agapito. Graduado en Matemáticas (mención en Finanzas, Universidad de Almería), cursando el Máster en Big Data, Data Science e IA (UCM).
