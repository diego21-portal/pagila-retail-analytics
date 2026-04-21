# Benchmarks

## Objetivo

Comparar el costo de responder las mismas preguntas de negocio:

- antes: con joins y agregaciones sobre tablas base / views normales
- después: con materialized views e índices dedicados

## Metodología

1. Cargar la base y el seed de negocio.
2. Ejecutar `ANALYZE`.
3. Correr `benchmarks/explain_before.sql`.
4. Correr `benchmarks/explain_after.sql`.
5. Comparar:
   - Execution Time
   - Planning Time
   - Buffers
   - tipo de scan (Seq Scan / Index Scan / Bitmap Heap Scan)
   - costo estimado

## Comandos

```bash
psql -U postgres -d pagila_retail_analytics -f benchmarks/explain_before.sql > benchmarks/before_output.txt
psql -U postgres -d pagila_retail_analytics -f benchmarks/explain_after.sql > benchmarks/after_output.txt