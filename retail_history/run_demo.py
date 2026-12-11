"""Import, sell, and verify SALES reports in a temporary PostgreSQL database."""

import argparse
import difflib
import os
from pathlib import Path
import subprocess
import sys
from uuid import uuid4


ROOT = Path(__file__).resolve().parents[1]
PSQL = os.environ.get("PSQL", "psql")
CONNECTION = dict(os.environ, PGCLIENTENCODING="UTF8")


def run(*args, capture=False, check=True):
    return subprocess.run(
        args, cwd=ROOT, env=CONNECTION, stdout=subprocess.PIPE if capture else None,
        encoding="utf-8", check=check,
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path, help="official Mendeley Download All ZIP")
    args = parser.parse_args()
    archive = args.archive.resolve()
    if not archive.is_file():
        parser.error(f"Archive not found: {archive}")
    database = f"sales_demo_{uuid4().hex}"
    admin = (PSQL, "-X", "-w", "-v", "ON_ERROR_STOP=1", "-d", "postgres")
    psql = (PSQL, "-X", "-w", "-v", "ON_ERROR_STOP=1", "-d", database)
    run(*admin, "-c", f"CREATE DATABASE {database}")
    try:
        run(*psql, "-f", "DATA/bootstrap.sql", "-f", "operations/install.sql")
        run(sys.executable, "retail_history/load.py", database, str(archive))
        run(sys.executable, "operations/test_concurrent_sale.py", database, "--retail")

        actual = run(
            *psql, "-Atq", "-f", "retail_history/verify_demo.sql",
            "-f", "retail_history/highlights.sql", capture=True,
        ).stdout.splitlines()
        expected = (ROOT / "retail_history/demo_expected.txt").read_text(
            encoding="utf-8-sig"
        ).splitlines()
        if actual != expected:
            difference = "\n".join(difflib.unified_diff(
                expected, actual, fromfile="expected", tofile="actual", lineterm="",
            ))
            raise ValueError(f"Import or report verification failed:\n{difference}")
        print("Verified: 125751 sales rows, 284755 inventory rows, 47859 matching pairs.")
        print("Verified: two registers, monthly sales and returns, pricing breakdown.")
    finally:
        if run(*admin, "-c", f"DROP DATABASE {database}", check=False).returncode:
            raise RuntimeError(f"Could not remove temporary database {database}")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, RuntimeError, subprocess.CalledProcessError) as error:
        sys.exit(str(error))
