# Criterio de normalización

La extensión del esquema buscó mantener el modelo transaccional en tercera forma normal (3FN), evitando redundancia y anomalías de inserción, actualización y borrado.

## Tablas incorporadas

### store_expense

Se separa de store porque una sucursal puede tener múltiples gastos en distintos períodos.
Dependencia funcional principal:
(expense_id) -> (store_id, expense_date, category, amount, description)

### film_acquisition_cost

Se separa de film porque el costo de adquisición es un dato de negocio específico, potencialmente versionable y no parte del catálogo descriptivo original.

### staff_scope

Permite modelar el alcance de visibilidad del personal sin repetir atributos de seguridad en múltiples tablas.

### audit_log

Se diseña como tabla independiente para desacoplar la auditoría del modelo operacional.

## Decisiones de diseño

No se almacenan métricas agregadas directamente en tablas operacionales para evitar inconsistencia.
Los indicadores consolidados se exponen mediante vistas y materialized views.