# Modelo de datos

Pagila conserva el catálogo, los clientes, el inventario, los alquileres y los pagos. Las extensiones registran gastos, costos de adquisición, alcance operativo y auditoría. El diagrama muestra las relaciones que sostienen la demo.

```mermaid
erDiagram
    STORE ||--o{ INVENTORY : tiene
    STORE ||--o{ STAFF : emplea
    STORE ||--o{ CUSTOMER : registra
    STAFF ||--o| STORE : gestiona
    FILM ||--o{ INVENTORY : identifica
    FILM ||--o{ FILM_CATEGORY : clasifica
    CATEGORY ||--o{ FILM_CATEGORY : agrupa
    INVENTORY ||--o{ RENTAL : origina
    CUSTOMER ||--o{ RENTAL : alquila
    STAFF ||--o{ RENTAL : registra
    RENTAL ||--o{ PAYMENT : se_cobra_mediante
    CUSTOMER ||--o{ PAYMENT : paga
    STAFF ||--o{ PAYMENT : registra
    STORE ||--o{ STORE_EXPENSE : incurre
    FILM ||--o{ FILM_ACQUISITION_COST : registra
    STORE ||--o{ STAFF_SCOPE : delimita
    STAFF ||--o{ STAFF_SCOPE : recibe
    STAFF ||--o{ STAFF_DB_IDENTITY : vincula
```

## Grano y claves

| Entidad | Cada fila representa | Clave y relaciones relevantes |
| --- | --- | --- |
| `inventory` | Una copia de una película en una tienda | `inventory_id`, enlaces a `film` y `store` |
| `rental` | El alquiler de una copia por un cliente | `rental_id`, enlaces a `inventory`, `customer` y `staff` |
| `payment` | Un cobro vinculado a un alquiler | `(payment_date, payment_id)`, enlaces a `customer`, `rental` y `staff`, con particiones históricas mensuales |
| `store_expense` | Un gasto registrado por una tienda en una fecha | `expense_id`, enlace a `store`, categoría, importe y clave estable opcional para el seed |
| `film_acquisition_cost` | Una adquisición o licencia registrada para una película | `acquisition_cost_id`, enlace a `film`, fecha, proveedor, moneda e importe |
| `staff_scope` | Una asignación de un empleado a una tienda durante un intervalo | `staff_scope_id`, enlaces a `staff` y `store`, fechas inclusivas |
| `staff_db_identity` | El vínculo entre un login de PostgreSQL y un empleado | `login_role`, enlace a `staff` |
| `audit_log` | Una inserción, actualización o eliminación auditada | `(audit_id, changed_at)`, tabla y clave de origen, login y estados anterior y posterior en JSONB |

La carga agrega las claves foráneas de pagos en la tabla particionada, incluida la cobertura de julio, y valida el gerente asignado a cada tienda. [Integridad del origen](../sql/00_init_pagila.sql)

La clave de registro en auditoría es una referencia descriptiva. El historial puede conservar eventos después de eliminar la fila original y registra cambios en varias tablas. [Operación de auditoría](operacion.md#auditoría-y-particiones)

## Linaje de reporting

- `payment → rental → inventory → store` sustenta los cobros por sucursal. `store_expense → store` sustenta los gastos. Se agregan por sucursal y mes antes de combinarlos.
- `payment → customer` sustenta la facturación por cliente pagador.
- `rental → inventory → film` sustenta los conteos de alquileres por película. `film_category` permite agrupar por categoría.
- Las vistas materializadas conservan el grano de sus vistas de origen y se actualizan en bloque. [Métricas](negocio.md#definiciones) · [Refresco](operacion.md#refresco-de-reporting)
