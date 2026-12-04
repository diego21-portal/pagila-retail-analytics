CREATE TABLE public.store_expense (
    expense_id   bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    store_id     integer NOT NULL,
    expense_date date NOT NULL,
    category     varchar(50) NOT NULL,
    amount       numeric(12,2) NOT NULL,
    description  text,
    seed_key     text UNIQUE,
    created_at   timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE public.store_expense IS 'Gastos operativos por sucursal, en USD.';
COMMENT ON COLUMN public.store_expense.category IS 'Identificador de categoría en minúsculas, por ejemplo rent o utilities.';
COMMENT ON COLUMN public.store_expense.seed_key IS 'Identificador estable de una fila del seed de demostración.';

CREATE TABLE public.film_acquisition_cost (
    acquisition_cost_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    film_id             integer NOT NULL,
    acquisition_date    date NOT NULL,
    cost_amount         numeric(12,2) NOT NULL,
    currency_code       char(3) NOT NULL DEFAULT 'USD',
    vendor_name         varchar(100),
    created_at          timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE public.film_acquisition_cost IS 'Costos de adquisición o licencia por película, con moneda explícita.';

CREATE TABLE public.staff_scope (
    staff_scope_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    staff_id       integer NOT NULL,
    store_id       integer NOT NULL,
    scope_type     varchar(30) NOT NULL DEFAULT 'store',
    valid_from     date NOT NULL DEFAULT ((CURRENT_TIMESTAMP AT TIME ZONE 'UTC')::date),
    valid_to       date,
    created_at     timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE public.staff_scope IS 'Asignaciones de acceso por empleado y sucursal, evaluadas con fecha UTC.';
COMMENT ON COLUMN public.staff_scope.valid_to IS 'Último día incluido. NULL representa una asignación sin fecha de fin.';

CREATE TABLE public.staff_db_identity (
    login_role regrole PRIMARY KEY,
    staff_id   integer NOT NULL
);

COMMENT ON TABLE public.staff_db_identity IS 'Asocia el rol de conexión de PostgreSQL con un empleado de Pagila.';
COMMENT ON COLUMN public.staff_db_identity.login_role IS 'Identidad del rol. Un nuevo rol con el mismo nombre tiene otra identidad.';
