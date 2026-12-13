"""Run once on a fresh PostgreSQL training cluster. Uses standard PG environment variables."""
import hashlib
import os
import subprocess
from pathlib import Path

os.chdir(Path(__file__).resolve().parent)
os.environ["PGCLIENTENCODING"] = "UTF8"
source = "docs_admin_lab"
out = Path("backups")
out.mkdir(exist_ok=True)


def run(*args):
    result = subprocess.run(args, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    text = result.stdout.decode("utf8", errors="replace")
    if result.returncode:
        raise RuntimeError(text)
    return text


def sql(db, *args):
    return run("psql", "-X", "-v", "ON_ERROR_STOP=1", "-d", db, *args)


def check(db):
    for file in ["03_grants.sql", "04_verify.sql", "05_permissions.sql"]:
        print(sql(db, "-f", file))
    digest = hashlib.sha256()
    for table, count in zip(["departments","document_types","documents","tags","document_tags"],[6,3,10,6,14]):
        rows = sql(db, "-At", "-c", f"SELECT row_to_json(t) FROM training.{table} t ORDER BY row_to_json(t)::text COLLATE \"C\"")
        if len(rows.splitlines()) != count:
            raise ValueError(table)
        digest.update(rows.encode())
    print(db, digest.hexdigest())
    return digest.digest()


run("createdb", "-T", "template0", source)
for file in ["01_seed.sql", "02_roles.sql"]:
    sql(source, "-f", file)
original = check(source)
for fmt, name in [("-Fc","lab25.dump"),("-Fp","lab25.sql"),("--schema-only","schema.sql")]:
    path = out / name
    if path.exists():
        raise FileExistsError(path)
    run("pg_dump", fmt, "-f", str(path), source)
    print(name, path.stat().st_size, hashlib.sha256(path.read_bytes()).hexdigest())
archive = str(out / "lab25.dump")
(out / "contents.txt").write_text(run("pg_restore","-l",archive),encoding="utf8")
for suffix in ("restore","plain","migrated"):
    target = "docs_admin_" + suffix
    run("createdb","-T","template0",target)
    if suffix == "plain":
        sql(target,"-1","-f",str(out / "lab25.sql"))
    else:
        flags = ["-O","-x"] if suffix == "migrated" else []
        run("pg_restore","-1","-e",*flags,"-d",target,archive)
    if check(target) != original:
        raise ValueError(target)
    print("PASS", target)
