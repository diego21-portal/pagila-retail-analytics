# Claves y normalización

Las extensiones mantienen los hechos en su propio grano. Cada gasto, adquisición y asignación tiene una clave de identidad. Las restricciones que representan reglas de negocio se aplican además de esa identidad.

| Entidad | Dependencia y regla de negocio |
| --- | --- |
| `store_expense` | `expense_id` determina la tienda, fecha, categoría, importe y detalle. Una tienda puede registrar más de un gasto de la misma categoría y fecha. |
| `film_acquisition_cost` | `acquisition_cost_id` determina la película, fecha, proveedor, moneda e importe. La combinación de película, fecha y proveedor identifica un costo, incluso cuando el proveedor es desconocido. |
| `staff_scope` | `staff_scope_id` identifica la asignación de un empleado a una tienda. Los intervalos del mismo empleado y tienda se mantienen sin solapamientos. La fecha final es inclusiva y `NULL` representa vigencia abierta. |
| `staff_db_identity` | `login_role` determina el empleado que representa. La asignación de un empleado a tiendas depende de `staff_scope`. |
| `audit_log` | La clave incluye el instante y el identificador porque el instante es la clave de particionado. Los estados de fila se guardan como JSONB para mantener el registro histórico de varias entidades. |

La clave foránea describe la relación entre entidades y las restricciones de importe y fechas limitan el dominio. Las vistas materializadas guardan agregados de lectura y dependen de refrescos explícitos. [Modelo](modelo.md) · [Operación](operacion.md)
