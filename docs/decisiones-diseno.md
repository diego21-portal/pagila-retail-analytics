# Decisiones de diseño

## Base inicial elegida

Se utilizó Pagila por ser un dataset relacional suficientemente rico para demostrar relaciones entre clientes, pagos, alquileres, inventario, staff y tiendas.

## Auditoría con triggers

Se eligió implementar auditoría mediante triggers para garantizar el registro automático de cambios críticos sin depender de la aplicación cliente.

## Seguridad

Se aplican roles y Row-Level Security para restringir el acceso por sucursal. Esta estrategia permite imponer reglas directamente en la base de datos.

## Reporting

Se utilizaron materialized views para reportes ejecutivos de alto costo, con el objetivo de reducir tiempos de respuesta en consultas repetitivas.

## Desnormalización controlada

No se desnormalizó el núcleo transaccional. Las agregaciones persistidas se limitaron a la capa analítica.