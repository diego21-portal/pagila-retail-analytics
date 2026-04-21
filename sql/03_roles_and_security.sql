BEGIN;

-- =========================================================
-- 1) ROLES FUNCIONALES (NOLOGIN)
-- =========================================================
DO $$

BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'app_admin') THEN
        CREATE ROLE app_admin NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'app_manager') THEN
        CREATE ROLE app_manager NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'app_analyst') THEN
        CREATE ROLE app_analyst NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'scope_store_1') THEN
        CREATE ROLE scope_store_1 NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'scope_store_2') THEN
        CREATE ROLE scope_store_2 NOLOGIN;
    END IF;
END $$;

-- =========================================================
-- 2) HARDENING DEL ESQUEMA PUBLIC
-- =========================================================
REVOKE CREATE ON SCHEMA public FROM PUBLIC;

-- acceso a objetos del esquema
GRANT USAGE ON SCHEMA public TO app_admin, app_manager, app_analyst;

-- solo admin puede crear objetos nuevos en public
GRANT CREATE ON SCHEMA public TO app_admin;

-- =========================================================
-- 3) ACCESO A LA BASE
--    Cambiá el nombre si tu DB tiene otro nombre
-- =========================================================

GRANT CONNECT ON DATABASE pagila_retail_analytics
TO app_admin, app_manager, app_analyst;

-- =========================================================
-- 4) PRIVILEGIOS SOBRE TABLAS BASE DE PAGILA
-- =========================================================
GRANT SELECT ON TABLE
    store,
    staff,
    customer,
    film,
    category,
    film_category,
    inventory,
    rental,
    payment
TO app_manager, app_analyst;

-- =========================================================
-- 5) PRIVILEGIOS SOBRE TABLAS NUEVAS
-- =========================================================

-- Admin: control total
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE
    store_expense,
    film_acquisition_cost,
    staff_scope,
    audit_log
TO app_admin;

-- Manager: opera gastos, consulta costos y su propio alcance
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE
    store_expense
TO app_manager;

GRANT SELECT ON TABLE
    film_acquisition_cost,
    staff_scope
TO app_manager;

-- Analyst: solo lectura de negocio
GRANT SELECT ON TABLE
    store_expense,
    film_acquisition_cost
TO app_analyst;

-- =========================================================
-- 6) PRIVILEGIOS SOBRE SECUENCIAS
--    IMPORTANTE: tus identity columns usan secuencias implícitas
-- =========================================================
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public
TO app_admin, app_manager;

-- =========================================================
-- 7) ROW-LEVEL SECURITY EN store_expense
-- =========================================================
ALTER TABLE store_expense ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS store_expense_admin_all ON store_expense;
DROP POLICY IF EXISTS store_expense_analyst_read_all ON store_expense;
DROP POLICY IF EXISTS store_expense_manager_select ON store_expense;
DROP POLICY IF EXISTS store_expense_manager_insert ON store_expense;
DROP POLICY IF EXISTS store_expense_manager_update ON store_expense;
DROP POLICY IF EXISTS store_expense_manager_delete ON store_expense;

-- Admin ve y modifica todo
CREATE POLICY store_expense_admin_all
ON store_expense
FOR ALL
TO app_admin
USING (true)
WITH CHECK (true);

-- Analyst ve todo, pero no escribe
CREATE POLICY store_expense_analyst_read_all
ON store_expense
FOR SELECT
TO app_analyst
USING (true);

-- Manager solo opera su sucursal
CREATE POLICY store_expense_manager_select
ON store_expense
FOR SELECT
TO app_manager
USING (
    (pg_has_role(current_user, 'scope_store_1', 'MEMBER') AND store_id = 1)
    OR
    (pg_has_role(current_user, 'scope_store_2', 'MEMBER') AND store_id = 2)
);

CREATE POLICY store_expense_manager_insert
ON store_expense
FOR INSERT
TO app_manager
WITH CHECK (
    (pg_has_role(current_user, 'scope_store_1', 'MEMBER') AND store_id = 1)
    OR
    (pg_has_role(current_user, 'scope_store_2', 'MEMBER') AND store_id = 2)
);

CREATE POLICY store_expense_manager_update
ON store_expense
FOR UPDATE
TO app_manager
USING (
    (pg_has_role(current_user, 'scope_store_1', 'MEMBER') AND store_id = 1)
    OR
    (pg_has_role(current_user, 'scope_store_2', 'MEMBER') AND store_id = 2)
)
WITH CHECK (
    (pg_has_role(current_user, 'scope_store_1', 'MEMBER') AND store_id = 1)
    OR
    (pg_has_role(current_user, 'scope_store_2', 'MEMBER') AND store_id = 2)
);

CREATE POLICY store_expense_manager_delete
ON store_expense
FOR DELETE
TO app_manager
USING (
    (pg_has_role(current_user, 'scope_store_1', 'MEMBER') AND store_id = 1)
    OR
    (pg_has_role(current_user, 'scope_store_2', 'MEMBER') AND store_id = 2)
);

-- =========================================================
-- 8) RLS EN staff_scope
--    Admin ve todo; manager solo su ámbito
-- =========================================================
ALTER TABLE staff_scope ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS staff_scope_admin_all ON staff_scope;
DROP POLICY IF EXISTS staff_scope_manager_select ON staff_scope;

CREATE POLICY staff_scope_admin_all
ON staff_scope
FOR ALL
TO app_admin
USING (true)
WITH CHECK (true);

CREATE POLICY staff_scope_manager_select
ON staff_scope
FOR SELECT
TO app_manager
USING (
    (pg_has_role(current_user, 'scope_store_1', 'MEMBER') AND store_id = 1)
    OR
    (pg_has_role(current_user, 'scope_store_2', 'MEMBER') AND store_id = 2)
);

COMMIT;