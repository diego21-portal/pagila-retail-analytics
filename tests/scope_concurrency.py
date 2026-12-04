"""Verifica que dos sesiones no puedan insertar alcances superpuestos en paralelo."""

import os
import subprocess
import sys
import time


def wait_for(psql, predicate, description):
    deadline = time.monotonic() + 15
    while time.monotonic() < deadline:
        result = subprocess.run(
            [*psql, "-c", predicate],
            check=True,
            stdout=subprocess.PIPE,
            text=True,
            timeout=5,
        )
        if result.stdout.strip() == "t":
            return
        time.sleep(0.25)
    raise RuntimeError(description)


def main():
    if len(sys.argv) < 2:
        raise SystemExit("Pasá el comando psql de la base de pruebas como argumento.")

    psql = [*sys.argv[1:], "-XqAt", "-v", "ON_ERROR_STOP=1"]
    writer_name = f"pagila_scope_writer_{os.getpid()}"
    waiter_name = f"pagila_scope_waiter_{os.getpid()}"
    fixture = """
        INSERT INTO public.staff_scope (staff_id, store_id, valid_from, valid_to)
        VALUES (1, 2, DATE '2190-01-01', DATE '2190-01-07');
    """

    writer = subprocess.Popen(psql, stdin=subprocess.PIPE, text=True)
    waiter = None
    try:
        writer.stdin.write(f"BEGIN;\nSET LOCAL application_name = '{writer_name}';\n{fixture}")
        writer.stdin.flush()
        wait_for(
            psql,
            f"""
            SELECT EXISTS (
                SELECT FROM pg_stat_activity
                WHERE application_name = '{writer_name}'
                  AND state = 'idle in transaction'
                  AND query LIKE 'INSERT INTO public.staff_scope%'
            )
            """,
            "La primera sesión no dejó el alcance pendiente.",
        )

        waiter = subprocess.Popen(psql, stdin=subprocess.PIPE, text=True)
        waiter.stdin.write(
            f"BEGIN;\nSET LOCAL application_name = '{waiter_name}';\n"
            f"SET LOCAL lock_timeout = '20s';\n{fixture}ROLLBACK;\n"
        )
        waiter.stdin.close()
        wait_for(
            psql,
            f"""
            SELECT EXISTS (
                SELECT FROM pg_stat_activity AS waiters
                JOIN pg_stat_activity AS blockers ON blockers.pid = ANY (pg_blocking_pids(waiters.pid))
                WHERE waiters.application_name = '{waiter_name}'
                  AND blockers.application_name = '{writer_name}'
            )
            """,
            "La segunda sesión no esperó al alcance superpuesto de la primera.",
        )

        writer.stdin.write("ROLLBACK;\n")
        writer.stdin.close()
        if writer.wait(timeout=10) != 0 or waiter.wait(timeout=10) != 0:
            raise RuntimeError("El alcance de la segunda sesión debía poder entrar tras el rollback.")
    finally:
        for process in (writer, waiter):
            if process is None:
                continue
            if not process.stdin.closed:
                process.stdin.close()
            try:
                process.wait(timeout=10)
            except subprocess.TimeoutExpired:
                process.kill()
                process.wait()

    print("La restricción de exclusión serializó los alcances superpuestos.")


if __name__ == "__main__":
    main()
