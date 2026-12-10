"""Import the verified Mendeley Data V1 archive into PostgreSQL."""

import argparse
import hashlib
import os
from pathlib import Path
import subprocess
import tempfile
from zipfile import BadZipFile, ZipFile


FILES = {
    "sales": (
        "retail_sales_ml_apl.csv",
        39_072_489,
        "da4763939baed1f46bfca7e893f9512a0294544494b1e794e5b8f2c59efbd2a1",
    ),
    "inventory": (
        "retail_inventory_ml_apl.csv",
        99_994_250,
        "c765678a26c2d024e8300b8f5b4a67cb2e2bde6e24213f202914557d000ce37d",
    ),
}


def unpack_verified(archive_path, destination):
    with ZipFile(archive_path) as archive:
        for filename, size, checksum in FILES.values():
            member = archive.getinfo(f"Retail Transactions and Stocks Data/{filename}")
            if member.file_size != size:
                raise ValueError(f"{filename}: unexpected size")
            digest = hashlib.sha256()
            with archive.open(member) as source, (destination / filename).open("wb") as target:
                for chunk in iter(lambda: source.read(1024 * 1024), b""):
                    digest.update(chunk)
                    target.write(chunk)
            if digest.hexdigest() != checksum:
                raise ValueError(f"{filename}: SHA-256 mismatch")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("database", help="target PostgreSQL database")
    parser.add_argument("archive", type=Path, help="official Download All ZIP")
    args = parser.parse_args()
    schema = Path(__file__).with_name("schema.sql").resolve()
    sql = ["TRUNCATE sales_retail.sales, sales_retail.inventory;"]
    for table, (filename, _, _) in FILES.items():
        sql.append(
            rf"\copy sales_retail.{table} FROM '{filename}' "
            "(FORMAT csv, HEADER MATCH, ENCODING 'UTF8')"
        )
        sql.append(f"ANALYZE sales_retail.{table};")

    try:
        with tempfile.TemporaryDirectory(prefix="sales-retail-") as directory:
            unpack_verified(args.archive, Path(directory))
            return subprocess.run(
                [os.environ.get("PSQL", "psql"), "-X", "-w", "-v", "ON_ERROR_STOP=1",
                 "-d", args.database, "-1", "-f", str(schema), "-f", "-"],
                cwd=directory, input="\n".join(sql) + "\n", text=True,
            ).returncode
    except (OSError, KeyError, ValueError, BadZipFile) as error:
        parser.exit(1, f"Import failed: {error}\n")


if __name__ == "__main__":
    raise SystemExit(main())
