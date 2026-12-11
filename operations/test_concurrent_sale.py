"""Run against a disposable SALES fixture database with operations installed."""

import os
import subprocess
import sys
import time
import unittest
from pathlib import Path
from uuid import uuid4


class ConcurrentSaleTest(unittest.TestCase):
    def test_two_registers_compete_for_last_unit(self):
        psql = [
            os.environ.get("PSQL", "psql"), "-X", "-w", "-Atq",
            "-v", "ON_ERROR_STOP=1", "-v", "VERBOSITY=verbose",
            "-d", sys.argv[1],
        ]
        connection_env = dict(os.environ, PGCLIENTENCODING="UTF8", PGCONNECT_TIMEOUT="5")

        def query(sql):
            return subprocess.run(
                psql, input=sql, env=connection_env, capture_output=True,
                encoding="utf-8", timeout=10, check=True,
            ).stdout.strip()

        use_retail = "--retail" in sys.argv
        fixture = "test_retail_fixture.sql" if use_retail else "test_fixture.sql"
        setup = Path(__file__).with_name(fixture).read_text(encoding="utf-8-sig")
        fixture_row = query(setup)
        self.assertTrue(fixture_row, "Could not seed the selected checkout fixture")
        store_id, product_id, price = fixture_row.split("|")
        store, product = int(store_id), int(product_id)
        attempt = f"sale_test_{uuid4().hex}"
        stock = f"store_id={store} AND product_id={product}"
        get_sale = f"SELECT sales_operations.record_sale({store}, {product},"

        def restore_fixture():
            query(
                f"DELETE FROM sales_operations.sale WHERE {stock} "
                f"AND terminal_id IN ('{attempt}_a', '{attempt}_b'); "
                f"DELETE FROM sales_operations.stock WHERE {stock};"
            )

            if use_retail:
                query(
                    f'DELETE FROM public."ТОВАР" WHERE "код"={product}; '
                    f'DELETE FROM public."МАГАЗИН" WHERE "код"={store};'
                )

        self.addCleanup(restore_fixture)
        with subprocess.Popen(
            psql, env=dict(connection_env, PGAPPNAME=f"{attempt}_a"),
            stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
            encoding="utf-8",
        ) as first:
            try:
                first.stdin.write(
                    "BEGIN ISOLATION LEVEL READ COMMITTED;\n"
                    f"{get_sale} '{attempt}_a', '1', 1);\n"
                )
                first.stdin.flush()
                deadline = time.monotonic() + 10
                while time.monotonic() < deadline:
                    if query(
                        "SELECT EXISTS (SELECT FROM pg_stat_activity "
                        f"WHERE application_name='{attempt}_a' "
                        "AND state='idle in transaction' AND query LIKE '%record_sale%')"
                    ) == "t":
                        break
                    if first.poll() is not None:
                        self.fail("The first register exited before acquiring the lock")
                    time.sleep(0.05)
                else:
                    self.fail("The first register did not acquire the lock")

                with subprocess.Popen(
                    psql + ["-c", f"SET TRANSACTION ISOLATION LEVEL READ COMMITTED; "
                            f"{get_sale} '{attempt}_b', '1', 1);"],
                    env=dict(connection_env, PGAPPNAME=f"{attempt}_b"),
                    stdout=subprocess.PIPE, stderr=subprocess.PIPE, encoding="utf-8",
                ) as second:
                    try:
                        deadline = time.monotonic() + 10
                        while time.monotonic() < deadline:
                            waiting = query(
                                "SELECT EXISTS (SELECT FROM pg_stat_activity a "
                                "JOIN pg_stat_activity b ON a.pid = ANY(pg_blocking_pids(b.pid)) "
                                f"WHERE a.application_name='{attempt}_a' "
                                f"AND b.application_name='{attempt}_b')"
                            )
                            if waiting == "t":
                                break
                            if first.poll() is not None or second.poll() is not None:
                                self.fail("A register exited before the lock conflict was observed")
                            time.sleep(0.05)
                        else:
                            self.fail("The second register did not wait for the first register")

                        first_output, first_error = first.communicate("COMMIT;\n", timeout=10)
                        self.assertEqual(first.returncode, 0, first_error)
                        self.assertEqual(first_output.strip(), price)
                        _, second_error = second.communicate(timeout=10)
                        self.assertNotEqual(second.returncode, 0)
                        self.assertIn("P0001: Insufficient stock", second_error)
                    finally:
                        if second.poll() is None:
                            second.kill()
            finally:
                if first.poll() is None:
                    first.kill()

        self.assertEqual(query(f"SELECT on_hand FROM sales_operations.stock WHERE {stock}"), "0")
        self.assertEqual(
            query(
                "SELECT terminal_id, receipt_no, quantity, unit_price "
                f"FROM sales_operations.sale WHERE {stock}"
            ),
            f"{attempt}_a|1|1|{price}",
        )


if __name__ == "__main__":
    if len(sys.argv) < 2 or sys.argv[2:] not in ([], ["--retail"]):
        sys.exit("Usage: python operations/test_concurrent_sale.py TEST_DATABASE [--retail]")
    unittest.main(argv=[sys.argv[0]], verbosity=2)
