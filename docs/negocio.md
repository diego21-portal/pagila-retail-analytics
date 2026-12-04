# Caso de negocio

Una cadena de alquiler audiovisual quiere ver los cobros y los gastos por sucursal, identificar sus clientes y películas más activos, y rastrear los cambios de sus registros operativos. El reporte mensual permite comparar sucursales y detectar períodos con gastos y sin cobros.

## Datos de la demostración

- El bootstrap usa la variante INSERT de Pagila, con dos sucursales y dos empleados. Los pagos van de enero a julio de 2022. La variante COPY se conserva como referencia de otro perfil del conjunto de datos. [Origen y licencias](../NOTICE.md)
- El seed de negocio usa fechas fijas. Crea 80 gastos entre enero y agosto de 2022, 60 costos de adquisición o licencia en USD y un alcance por sucursal para cada empleado. Agosto permite verificar el caso de gastos sin cobros. [Seed](../seed/extra_business_data.sql)
- El proyecto demuestra análisis histórico. Los pagos se cargan en las particiones mensuales de la muestra de 2022. Para datos de períodos adicionales se requiere definir el nuevo alcance de datos y agregar las particiones de pago correspondientes.

## Definiciones

| Métrica | Grano | Regla |
| --- | --- | --- |
| Cobros por sucursal | Sucursal y mes | Suma de pagos asignados a la tienda de la copia alquilada. El mes se calcula en `America/Argentina/Mendoza`. |
| Gastos por sucursal | Sucursal y mes | Suma de gastos registrados, agrupados por el mes de `expense_date`. |
| Resultado operativo | Sucursal y mes con cobros o gastos | Cobros menos gastos registrados. Cuando falta uno de los dos componentes, su importe se toma como cero. |
| Facturación por cliente | Cliente pagador | Suma de los pagos del cliente. El porcentaje acumulado usa el total de los clientes con pagos. |
| Alquileres por película | Película | Cuenta las filas de alquiler asociadas a sus copias. Las categorías se aplican en la consulta de ranking. |
| Cobros frente a costo de adquisición | Película, año 2022 | Divide los cobros de 2022 por los costos de adquisición de 2022 en USD. Si falta costo aplicable, la relación queda en `NULL`. |

La demo trata los cobros y gastos como USD. El resultado operativo mide un saldo de cobros y gastos cargados. Los costos de adquisición, impuestos, amortización y ajustes contables quedan fuera de esa fórmula. El proyecto usa el costo de adquisición para una comparación separada por película.

## Perfiles de uso

Gerencia opera los gastos de sus tiendas activas. Análisis consulta los reportes globales y datos de negocio de lectura. Administración mantiene costos, gastos, asignaciones y auditoría. [Permisos y aprovisionamiento](operacion.md#acceso-por-rol)
