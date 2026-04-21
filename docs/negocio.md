# Contexto de negocio

Pagila Retail Analytics modela una cadena multisucursal de alquiler y gestión de inventario audiovisual.

El negocio necesita:

- controlar ingresos por sucursal
- medir rentabilidad real considerando costos y gastos
- analizar comportamiento de clientes
- restringir el acceso a la información según el rol del usuario
- auditar operaciones críticas

## Problemas detectados

La base original Pagila permite gestionar alquileres, pagos, clientes e inventario, pero no contempla:

- gastos operativos por sucursal
- costo de adquisición por película
- control detallado de acceso por sucursal
- auditoría de cambios
- reporting ejecutivo persistido

## Objetivo del proyecto

Extender Pagila para convertirla en una base de datos orientada a operación y analítica, aplicando buenas prácticas de modelado, integridad, seguridad y rendimiento.

## Usuarios del sistema

- Administrador general
- Gerente de sucursal
- Analista
- Personal operativo

## Alcance

Este proyecto incluye:

- extensión del modelo relacional
- restricciones de integridad
- funciones y triggers
- seguridad por roles y Row-Level Security
- vistas analíticas y materialized views
- optimización de consultas críticas