-- Aísla los índices de ranking sobre las mismas copias temporales.
CREATE TEMP TABLE bench_customer_ranking ON COMMIT DROP AS
TABLE public.mv_top_customers_by_revenue;

CREATE TEMP TABLE bench_film_ranking ON COMMIT DROP AS
TABLE public.mv_most_rented_films;

ALTER TABLE bench_customer_ranking ADD PRIMARY KEY (customer_id);
ALTER TABLE bench_film_ranking ADD PRIMARY KEY (film_id);
ANALYZE bench_customer_ranking, bench_film_ranking;

\set report_schema pg_temp
\unset monthly_source
\set customer_source bench_customer_ranking
\set film_source bench_film_ranking

\echo 'Copias temporales con las claves únicas'
\ir explain_reports.sql

CREATE INDEX ON bench_customer_ranking (total_revenue DESC, customer_id);
CREATE INDEX ON bench_film_ranking (total_rentals DESC, film_id);

\echo 'Mismas copias temporales con índices de ranking'
\ir explain_reports.sql
