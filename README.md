# Proyecto integrador: ETL y data mart de Jardinería

Repositorio con todas las evidencias de aprendizaje de **Bases de Datos II** (Institución Universitaria Digital de Antioquia).

El proyecto parte de la base de datos transaccional **Jardinería**, copia los datos relevantes a una base de datos **Staging**, los limpia y los carga en un **data mart con modelo estrella**, que permite responder preguntas de ventas.

- **Grupo:** 12
- **Integrantes:** Néstor Santiago Avendaño Pérez
- **Herramientas:** MariaDB, HeidiSQL, dbdiagram.io y Git

## Estructura del repositorio

```
├── 00_base_origen/
│   ├── jardineria_mariadb.sql
│   └── README.md
├── EA1_modelo_estrella/
│   ├── diagrama/        img_diagrama.png
│   ├── documento/       EA1_Grupo#12_ModeloEstrella_Jardineria.pdf
│   └── scripts/         CreacionJardineria.sql
├── EA2_staging/
│   ├── backups/         BK_jardineria.sql, BK_staging_jardineria.sql
│   ├── documento/       EA2_Grupo#12_ Staging _Jardineria.docx
│   └── scripts/         jardineria_mariadb.sql, script_staging_jardineria.sql
├── EA3_proceso_etl/
│   ├── backups/         BK_jardineria.sql, BK_staging_jardineria.sql, BK_jardineria_dm_final.sql
│   ├── documento/       EA3_Grupo#12_ProcesoETL.pdf
│   └── scripts/         EA3_ETL_completo.sql, scripts.txt
└── pruebas_calidad_datos/
    ├── resultados/      resultados_pruebas_01.png, resultados_pruebas_02.png
    └── scripts/         01_calidad_origen_staging_transformado.sql,
                         02_calidad_datamart.sql, 03_resumen.sql
```

## Contenido de cada carpeta

### [00_base_origen](00_base_origen)
Script de la base Jardinería adaptado para MariaDB. Se cambió `identity(1,1)` por `AUTO_INCREMENT`, se reemplazaron los nombres de categoría de los productos por su identificador y se desactivaron las llaves foráneas durante la carga, porque el script original tiene registros que apuntan a datos que no existen.

### [EA1_modelo_estrella](EA1_modelo_estrella)
**Evidencia 1: modelo estrella de un data mart.** Diseño de la tabla de hechos `Fact_Ventas` y las dimensiones `Dim_Tiempo`, `Dim_Producto` y `Dim_Cliente`, con su diagrama, el informe en PDF y el script original de la base Jardinería con el que se trabajó.

### [EA2_staging](EA2_staging)
**Evidencia 2: base de datos Staging.** Análisis de los datos del origen, diseño de las tablas `stg_` y consultas `INSERT ... SELECT` que copian los registros desde Jardinería. Incluye el informe, los scripts y las copias de seguridad (BK) de las dos bases.

### [EA3_proceso_etl](EA3_proceso_etl)
**Evidencia 3: proceso de transformación y carga.** Proceso ETL completo (origen, Staging y data mart final `jardineria_dm_final`):

- **Extracción:** copia del origen a Staging, con un control de filas y sumas de verificación.
- **Transformación:** corrección de tildes, eliminación de espacios sobrantes, países en español, unificación del cliente duplicado, separación de registros huérfanos y cálculo de campos nuevos (`total_linea`, `margen_unitario`).
- **Carga:** inserción de los datos limpios en el data mart.

El script `EA3_ETL_completo.sql` reúne todo el proceso, y las carpetas `documento` y `backups` traen el informe y las copias de seguridad.

### [pruebas_calidad_datos](pruebas_calidad_datos)
**Evidencia 4: pruebas de calidad de datos.** Cada prueba cuenta los registros que incumplen una regla y guarda el resultado en la tabla `jardineria_calidad.resultado_pruebas`, con estado `OK`, `AVISO` o `FALLA`.

| Script | Qué hace |
|---|---|
| `01_calidad_origen_staging_transformado.sql` | Pruebas sobre el origen, Staging y las tablas transformadas |
| `02_calidad_datamart.sql` | Pruebas sobre el data mart final |
| `03_resumen.sql` | Resumen por capa y detalle de lo que falló |

Dimensiones evaluadas: integridad referencial, unicidad, validez, completitud, formato, consistencia, exactitud y conciliación entre capas. Las capturas de la ejecución están en `resultados/`.

## Cómo reproducir el trabajo

Ejecutar los scripts en HeidiSQL (F9), en este orden:

1. `00_base_origen/jardineria_mariadb.sql`: crea y carga la base `jardineria`.
2. `EA2_staging/scripts/script_staging_jardineria.sql`: crea `staging_jardineria` y copia los datos.
3. `EA3_proceso_etl/scripts/EA3_ETL_completo.sql`: extracción, transformación y carga al data mart final.
4. `pruebas_calidad_datos/scripts/`: pruebas de calidad, en orden numérico (01, 02 y 03).

Las copias de seguridad de `backups/` permiten restaurar cada base directamente.

> La entrega 1 usó la versión original del script de Jardinería (`CreacionJardineria.sql`), donde el producto se identifica con un número. Las entregas 2 y 3 usan la versión adaptada de `00_base_origen/`, donde el producto se identifica con un código de texto (por ejemplo `AR-001`).

## Resultados del análisis

| Pregunta de negocio | Resultado |
|---|---|
| Producto más vendido | Thymus Vulgaris (961 unidades) |
| Categoría con más productos | Ornamentales (154 productos) |
| Año con más ventas | 2008 |

## Calidad de los datos

Los errores del origen se arrastran a Staging, que es una copia fiel, y se corrigen en la transformación:

| Capa | Pruebas con falla |
|---|---|
| Origen | 8 |
| Staging | 5 |
| Transformado | 0 |
| Data mart | 0 |

Los errores encontrados en el origen son: pedidos de un cliente que no existe, líneas de detalle de pedidos que no existen, un cliente duplicado, textos con tildes mal codificadas, nombres con espacios sobrantes, pedidos con fecha esperada anterior a la fecha del pedido y pedidos entregados sin fecha de entrega.
