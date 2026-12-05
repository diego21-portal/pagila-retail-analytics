# Decisiones de diseño

| Decisión | Motivo | Consecuencia |
| --- | --- | --- |
| Conservar Pagila vendorizada y cargar la variante INSERT | Partir de un esquema conocido y usar un perfil coherente con la demo de dos tiendas | La instalación documentada usa PostgreSQL 18 y el rol `postgres` que figura como propietario en el dump. |
| Compartir una secuencia de bootstrap | Usar los mismos objetos, seed y refresco en Docker y en la instalación manual | La secuencia trabaja en una base nueva. La transición desde el esquema anterior requiere reconciliar datos. |
| Combinar roles de grupo y RLS | Separar capacidades de negocio y alcance por sucursal | Gerencia inicia sesión con una identidad vinculada a `staff`. Análisis tiene acceso explícito a reportes globales. |
| Registrar eventos con triggers | Escribir la auditoría en la misma transacción que modifica el dato | Un rollback revierte tanto el cambio como su evento. Los permisos de operación y la escritura de auditoría están separados. |
| Particionar la auditoría por mes UTC | Facilitar el mantenimiento por fecha y permitir poda con filtros temporales | Se requiere extender el horizonte e inspeccionar la partición por defecto. |
| Exponer vistas normales y materializadas | Mantener una definición de cada métrica y medir el costo de servirla desde resultados almacenados | El refresco consume recursos y puede bloquear lecturas. Las vistas normales reflejan cambios confirmados de inmediato. |
| Usar fechas de negocio fijas en la demo | Comparar resultados y planes entre instalaciones | Los datos muestran un período histórico de 2022. Los eventos de auditoría reflejan la fecha real de instalación. |

[Procedimientos de operación](operacion.md) · [Metodología de medición](rendimiento.md)
