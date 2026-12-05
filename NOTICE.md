# Atribución de Pagila

Los tres dumps SQL de `sql/pagila_source/` provienen de [Pagila](https://github.com/devrimgunduz/pagila), proyecto mantenido por Devrim Gündüz a partir de [Sakila](https://dev.mysql.com/doc/sakila/en/). Los archivos coinciden con los blobs de la revisión [`93126fa51ec4833fee75f3042d7fe7760a8d5522`](https://github.com/devrimgunduz/pagila/tree/93126fa51ec4833fee75f3042d7fe7760a8d5522).

- `pagila-schema.sql` contiene el esquema original.
- `pagila-insert-data.sql` es el perfil de referencia para este proyecto, con dos tiendas y dos empleados.
- `pagila-data.sql` usa COPY y contiene un perfil ampliado de 500 tiendas y 1.500 empleados. También difieren las relaciones entre películas y categorías.

Se conserva el archivo de licencia de esa revisión, que incluye el aviso de copyright y un texto tipo MIT. El README de upstream indicaba PostgreSQL License. Upstream [armonizó el texto de licencia en 2026](https://github.com/devrimgunduz/pagila/commit/deb2a885c6be7a519a33dd658273e9d97eaf009a). Se incluye también el texto actualizado de la licencia PostgreSQL de Pagila. [Aviso histórico](sql/pagila_source/LICENSE.txt) · [Licencia PostgreSQL de Pagila](sql/pagila_source/LICENSE-PostgreSQL.txt)

Las extensiones, pruebas y documentación de este portafolio son componentes propios. La elección de licencia para esos componentes queda a cargo de su autor.
