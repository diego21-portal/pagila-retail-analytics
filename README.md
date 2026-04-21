# Pagila Retail Analytics

Sistema PostgreSQL para operación y analítica de una cadena multisucursal de alquiler, construido sobre **Pagila** y extendido con componentes de negocio, seguridad, auditoría, reporting y optimización.

El proyecto transforma la base de ejemplo **Pagila** en una solución más cercana a un caso real de trabajo: incorpora costos, gastos operativos, control de acceso por roles y por sucursal, trazabilidad de cambios, vistas analíticas, materialized views, particionado e índices pensados para rendimiento.

---

## Objetivo del proyecto

Este repositorio busca demostrar, en un único proyecto, competencias reales de bases de datos con PostgreSQL:

- modelado y extensión de un esquema existente
- aplicación de reglas de integridad
- uso de funciones y triggers
- control de acceso con roles y Row-Level Security
- reporting con views y materialized views
- optimización con índices y análisis de planes
- administración de crecimiento con particionado
- documentación técnica y estructura mantenible para trabajo en equipo

No es un repositorio de consultas sueltas.
Es un proyecto de base de datos diseñado como si fuera el backend de información de una cadena de alquiler multisucursal.

---

## Caso de negocio

La base original de Pagila permite gestionar películas, inventario, clientes, alquileres, pagos, tiendas y staff. Sin embargo, no cubre completamente necesidades típicas de un entorno de negocio real, como por ejemplo:

- gastos operativos por sucursal
- costo de adquisición o licencia de películas
- seguridad basada en roles y alcance por sucursal
- auditoría de operaciones críticas
- reporting persistido para consultas repetitivas
- estrategia de rendimiento y crecimiento del esquema

Este proyecto agrega esas capacidades y organiza la solución en capas para que sea más clara, mantenible y escalable.

---

## Qué demuestra técnicamente

### Modelado y teoría de bases de datos

- extensión controlada del esquema relacional
- separación entre capa transaccional y capa analítica
- uso de claves primarias, foráneas, `CHECK`, `UNIQUE` y `NOT NULL`
- justificación de normalización y desnormalización controlada

### Seguridad

- roles funcionales
- permisos con `GRANT`
- restricciones de acceso por fila con **Row-Level Security**
- separación entre administración, gerencia y análisis

### Lógica de negocio

- funciones en PL/pgSQL
- triggers de auditoría
- validaciones automáticas sobre inserciones y actualizaciones

### Analítica

- views reutilizables para reporting
- materialized views para acelerar consultas repetidas
- uso de funciones de ventana en consultas de demo

### Rendimiento y mantenimiento

- índices sobre tablas y materialized views
- benchmarks con `EXPLAIN ANALYZE`
- particionado de auditoría por rango temporal

---

## Estructura del proyecto

```text
pagila-retail-analytics/
├─ README.md
├─ docker-compose.yml
├─ docs/
│  ├─ negocio.md
│  ├─ modelo-er.png
│  ├─ normalizacion.md
│  ├─ decisiones-diseno.md
│  └─ rendimiento.md
├─ sql/
│  ├─ pagila_source/
│  │  ├─ pagila-data.sql
│  │  ├─ pagila-insert-data.sql
│  │  └─ pagila-schema.sql
│  ├─ 00_init_pagila.sql
│  ├─ 01_schema_extensions.sql
│  ├─ 02_constraints.sql
│  ├─ 03_roles_and_security.sql
│  ├─ 04_functions_and_triggers.sql
│  ├─ 05_reporting_views.sql
│  ├─ 06_materialized_views.sql
│  ├─ 07_indexes.sql
│  ├─ 08_partitioning.sql
│  └─ 09_demo_queries.sql
├─ benchmarks/
│  ├─ explain_before.sql
│  ├─ explain_after.sql
│  └─ notes.md
└─ seed/
   └─ extra_business_data.sql
```

---

## Descripción de carpetas

### `docs/`

Documentación conceptual y técnica del proyecto.

- **negocio.md:** contexto, problema y alcance del sistema
- **modelo-er.png:** diagrama entidad-relación
- **normalizacion.md:** explicación del criterio de diseño y normalización
- **decisiones-diseno.md:** justificación de elecciones técnicas
- **rendimiento.md:** mejoras aplicadas y razonamiento de performance

### `sql/`

Scripts principales del proyecto, ejecutados en orden.

- **00_init_pagila.sql:** carga Pagila base
- **01_schema_extensions.sql:** crea nuevas tablas del proyecto
- **02_constraints.sql:** aplica integridad referencial y reglas de negocio
- **03_roles_and_security.sql:** define roles, privilegios y RLS
- **04_functions_and_triggers.sql:** automatiza auditoría y validaciones
- **05_reporting_views.sql:** crea views analíticas
- **06_materialized_views.sql:** persiste reportes frecuentes
- **07_indexes.sql:** agrega índices para acelerar consultas
- **08_partitioning.sql:** implementa particionado de auditoría
- **09_demo_queries.sql:** consultas de demostración para mostrar valor del proyecto

### `seed/`

- Carga de datos adicionales para enriquecer el escenario de negocio.

- **extra_business_data.sql:** inserta gastos, costos y datos de apoyo para reporting

### `benchmarks/`

Consultas y notas orientadas a medir mejora de rendimiento.

- **explain_before.sql:** planes previos
- **explain_after.sql:** planes posteriores
- **notes.md:** interpretación de resultados

## Tecnologías utilizadas

- **PostgreSQL**
- **PL/pgSQL**
- **Docker / Docker Compose**
- **Pagila como dataset base**
- **SQL analítico con agregaciones, joins y window functions**

---

## Requisitos

### Opción 1: ejecución con Docker

Recomendado para levantar el proyecto de forma rápida y reproducible.

Necesitás tener instalado:

- **Docker**
- **Docker Compose**
  
### Opción 2: ejecución local manual

Necesitás tener instalado:

- **PostgreSQL**
- **psql**
- **permisos para crear base de datos y roles**

## Instalación rápida con Docker

Esta es la forma recomendada para probar el proyecto completo.

1. Clonar el repositorio

```bash
git clone <URL_DEL_REPOSITORIO>
cd pagila-retail-analytics
```

2. Levantar los servicios

```bash
docker compose up -d
```

3. Verificar logs

```bash
docker compose logs -f
```

1. Conectarse a PostgreSQL dentro del contenedor
docker exec -it pagila-retail-analytics-db psql -U postgres -d pagila_retail_analytics
1. Ejecutar las consultas de demostración
docker exec -it pagila-retail-analytics-db psql -U postgres -d pagila_retail_analytics -f /project/sql/09_demo_queries.sql

Si tu docker-compose.yml usa otros nombres de servicio, contenedor, usuario o base, ajustá esos valores según tu configuración.

## Instalación manual sin Docker

1. Crear base de datos

```bash
CREATE DATABASE pagila_retail_analytics;
```

2. Posicionarte en la raíz del proyecto

```bash
cd pagila-retail-analytics
```

3. Ejecutar los scripts en orden

```bash
psql -U postgres -d pagila_retail_analytics -f sql/00_init_pagila.sql
psql -U postgres -d pagila_retail_analytics -f sql/01_schema_extensions.sql
psql -U postgres -d pagila_retail_analytics -f sql/02_constraints.sql
psql -U postgres -d pagila_retail_analytics -f sql/03_roles_and_security.sql
psql -U postgres -d pagila_retail_analytics -f sql/04_functions_and_triggers.sql
psql -U postgres -d pagila_retail_analytics -f sql/05_reporting_views.sql
psql -U postgres -d pagila_retail_analytics -f sql/06_materialized_views.sql
psql -U postgres -d pagila_retail_analytics -f sql/07_indexes.sql
psql -U postgres -d pagila_retail_analytics -f sql/08_partitioning.sql
psql -U postgres -d pagila_retail_analytics -f seed/extra_business_data.sql
psql -U postgres -d pagila_retail_analytics -f sql/09_demo_queries.sql
```

---

## Orden lógico de construcción

El proyecto está pensado para ejecutarse en esta secuencia:

**00_init_pagila.sql**

Carga el esquema original de Pagila y sus datos base.

**01_schema_extensions.sql**

Agrega nuevas entidades del negocio, como gastos operativos, costos de adquisición, alcance del staff y auditoría.

**02_constraints.sql**

Conecta las extensiones con Pagila mediante claves foráneas y aplica reglas de negocio con restricciones.

**03_roles_and_security.sql**

Implementa seguridad con roles y políticas de acceso.

**04_functions_and_triggers.sql**

Automatiza validaciones y auditoría.

**05_reporting_views.sql**

Define vistas reutilizables para reporting.

**06_materialized_views.sql**

Materializa resultados costosos para acelerar consultas repetidas.

**07_indexes.sql**

Optimiza acceso a tablas y materialized views.

**08_partitioning.sql**

Administra crecimiento particionando audit_log.

**09_demo_queries.sql**

Muestra resultados y consultas útiles de negocio.

---

## Extensiones del modelo

El proyecto agrega las siguientes tablas principales:

store_expene

Registra gastos operativos por sucursal.

film_acquisition_cost

Modela el costo o licencia asociado a películas.

staff_scope

Define el alcance operativo del personal.

audit_log

Almacena trazabilidad de cambios sobre tablas críticas.

Estas extensiones permiten responder preguntas de negocio que Pagila base no resuelve por sí sola.

Seguridad implementada

La solución incorpora una estrategia de seguridad en dos niveles:

1. Permisos por rol

Roles diferenciados para administración, gerencia y análisis.

2. Restricción por filas

Uso de Row-Level Security para limitar qué registros puede ver u operar cada perfil según sucursal o alcance.

Esto hace que la seguridad no dependa solo de la aplicación, sino también de la base de datos.

---

## Auditoría

El proyecto incluye una capa de auditoría basada en triggers:

- registro automático de `INSERT`
- registro automático de `UPDATE`
- registro automático de `DELETE`

La tabla audit_log permite conocer:

- tabla afectada
- tipo de operación
- usuario
- momento del cambio
- estado previo y posterior del registro
- Reporting

El proyecto distingue claramente dos niveles de análisis:

**Views**

Pensadas para encapsular lógica analítica reutilizable.

**Materialized Views**

Pensadas para mejorar tiempos de respuesta en consultas frecuentes o costosas.

Esto permite demostrar una arquitectura más realista que una sola capa de consultas ad hoc.

---

## Rendimiento

La optimización se trabajó mediante:

- índices en tablas nuevas
- índices en materialized views
- análisis de planes con EXPLAIN ANALYZE
- comparación antes/después en la carpeta benchmarks/

El objetivo no fue “agregar índices porque sí”, sino justificar mejoras concretas en consultas relevantes.

---

## Benchmarks

Para medir el impacto del diseño analítico y de los índices, se incluyen scripts de benchmark.

- Ejecutar benchmark previo

```bash
 psql -U postgres -d pagila_retail_analytics -f benchmarks/explain_before.sql
```

-Ejecutar benchmark posterior

```bash
psql -U postgres -d pagila_retail_analytics -f benchmarks/explain_after.sql
```

---

## Qué analizar

- tiempo de ejecución
- tipo de scan
- costo estimado
- buffers
- diferencia entre consultar tablas base y materialized views
- Datos adicionales (seed/)

La carpeta seed/ incorpora datos extra para enriquecer el escenario analítico.

Esto permite que los reportes y benchmarks no dependan solamente del dataset original de Pagila, sino también de información agregada para el caso de negocio del proyecto.

---

## Consultas de demostración

El archivo `sql/09_demo_queries.sql` contiene ejemplos orientados a mostrar valor real del sistema, como por ejemplo:

- resultado operativo por sucursal y período
- ranking de sucursales
- clientes con mayor facturación
- películas más alquiladas
- trazabilidad de auditoría
- composición de gastos
- consultas con funciones de ventana

Es el archivo ideal para mostrar el proyecto en una presentación, entrevista o revisión técnica.

---

## Trabajo en equipo y mantenibilidad

Este repositorio está organizado para facilitar colaboración entre varias personas.

Recomendaciones para trabajar en equipo

- no modificar varios scripts de etapas distintas sin documentarlo
- mantener el orden secuencial de archivos SQL
- documentar cada decisión importante en docs/
- justificar cada índice nuevo con un caso de uso o benchmark
- evitar mezclar lógica de negocio, seguridad y reporting en un mismo archivo

---

## Convención recomendada

- cambios estructurales: sql/
- datos de prueba: seed/
- documentación: docs/
- medición de rendimiento: benchmarks/

---

## Cómo extender o mejorar el proyecto

Algunas líneas de mejora posibles:

- agregar nuevas métricas de rentabilidad
- incorporar cohortes o churn de clientes
- sumar procedimientos de carga incremental
- automatizar refresh de materialized views
- ampliar RLS a más tablas
- versionar migraciones con una herramienta como Flyway o Liquibase
- exponer esta base detrás de una API
- Documentación complementaria

---

## Leé también:

- docs/negocio.md
- docs/normalizacion.md
- docs/decisiones-diseno.md
- docs/rendimiento.md

Esos archivos explican el proyecto más allá del código y ayudan a entender el razonamiento detrás del diseño.

---

## Estado del proyecto

Proyecto académico-profesional orientado a portfolio técnico y demostración de habilidades de bases de datos con PostgreSQL.

Actualmente incluye:

- base transaccional inicial
- capa de seguridad
- capa de auditoría
- capa analítica
- optimización
- benchmarking
- documentación estructurada# pagila-retail-analytics
