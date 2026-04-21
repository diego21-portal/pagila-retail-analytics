# Estrategia de rendimiento

## Consulta 1: ingresos mensuales por sucursal

Problema:
La consulta requería joins múltiples entre payment, rental, inventory y store, con agregación por período.

### Antes

- ejecución con sequential scans
- alto costo estimado
- tiempo mayor al esperado

### Mejora aplicada

- índice sobre payment(payment_date)
- índice compuesto sobre inventory(store_id, film_id)

### Después

- menor costo estimado
- reducción del tiempo de ejecución
- mejor uso de índices

## Consulta 2: top clientes por facturación

...