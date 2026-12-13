"""Repeatable PostgreSQL lab in a disposable, loopback-only cluster."""
import os
import secrets
import shutil
import socket
import subprocess
import sys
import tempfile
from pathlib import Path

SOURCE = Path(__file__).resolve().parent
DATABASES = ("docs_admin_lab", "docs_admin_restore", "docs_admin_plain", "docs_admin_migrated")
LOGINS = {
    "lab25_analyst": ("SELECT count(*) FROM training.documents;", "10",
                      "UPDATE training.documents SET status='draft' WHERE false;"),
    "lab25_operator": ("""BEGIN;
        INSERT INTO training.documents(reg_no,title,created_on,department_id,type_id)
        VALUES ('LOGIN-TEST','Test',CURRENT_DATE,1,1);
        UPDATE training.documents SET status='review' WHERE reg_no='LOGIN-TEST' RETURNING status;
        ROLLBACK;""", "review", "DELETE FROM training.documents WHERE false;"),
    "lab25_auditor": ("SELECT count(*) FROM training.documents JOIN training.document_types USING(type_id);",
                      "10", "SELECT count(*) FROM training.tags;"),
}


def binaries():
    found = shutil.which("pg_ctl")
    folder = Path(found).parent if found else Path("C:/Program Files/PostgreSQL/17/bin")
    if not all(shutil.which(cmd, path=str(folder)) for cmd in
               ("initdb", "pg_ctl", "psql", "pg_dump", "pg_restore", "createdb")):
        raise SystemExit("Додайте каталог bin PostgreSQL 17 до PATH.")
    return folder


def check_logins(folder, env):
    def query(db, user, password, sql):
        return subprocess.run(
            ["psql", "-X", "-qAt", "-w", "-v", "ON_ERROR_STOP=1", "-v", "VERBOSITY=verbose", "-d", db],
            input=sql, cwd=folder, env=dict(env, PGUSER=user, PGPASSWORD=password),
            capture_output=True, encoding="utf8", errors="replace", timeout=30)

    for role, (allowed, expected, denied) in LOGINS.items():
        password = secrets.token_hex(24)
        # Fixed role names and a hex-only secret. Pass SQL on stdin, never in argv or the report.
        setup = query(DATABASES[0], env["PGUSER"], env["PGPASSWORD"],
                      f"ALTER ROLE {role} PASSWORD '{password}';")
        if setup.returncode:
            raise RuntimeError(f"Не вдалося налаштувати вхід {role}")
        for db in DATABASES:
            result = query(db, role, password, "SELECT session_user, current_user;\n" + allowed)
            if result.returncode or result.stdout.splitlines() != [f"{role}|{role}", expected]:
                raise RuntimeError(f"{db} {role} — вхід або дозволена дія не пройшли")
            refusal = query(db, role, password, denied)
            if refusal.returncode != 3 or "42501:" not in refusal.stderr:
                raise RuntimeError(f"{db} {role} — немає очікуваної відмови 42501")
            print(f"PASS LOGIN {db} {role} ALLOW OK DENY 42501", flush=True)


def main():
    bin_dir = binaries()
    with tempfile.TemporaryDirectory(prefix="iaz25_") as d:
        folder = Path(d)
        for file in ["run.py", "01_seed.sql", "02_roles.sql", "03_grants.sql", "04_verify.sql", "05_permissions.sql"]:
            shutil.copyfile(SOURCE / file, folder / file)
        env = {k: v for k, v in os.environ.items() if not k.upper().startswith("PG")}
        with socket.socket() as sock:
            sock.bind(("127.0.0.1", 0))
            port = str(sock.getsockname()[1])
        env.update(PGHOST="127.0.0.1", PGPORT=port, PGUSER="tester", PGPASSWORD=secrets.token_hex(24),
                   PGCLIENTENCODING="UTF8", PYTHONIOENCODING="utf8", PATH=str(bin_dir) + os.pathsep + env["PATH"])

        def pg(cmd, *args):
            subprocess.run([shutil.which(cmd, path=str(bin_dir)), *args], cwd=d, env=env, check=True,
                           stdout=subprocess.DEVNULL)

        print("2.5 | Підготовка тимчасового сервера PostgreSQL…", flush=True)
        pw = folder / "init.txt"
        pw.write_text(env["PGPASSWORD"] + "\n", encoding="ascii")
        try:
            pg("initdb", "-D", "db", "-U", "tester", "-A", "scram-sha-256", "--pwfile=init.txt",
               "--locale=C", "-E", "UTF8", "--no-sync")
        finally:
            pw.unlink(missing_ok=True)
        pg("pg_ctl", "-D", "db", "-l", "server.log", "-o", f"-h 127.0.0.1 -p {port}" + (" -k ''" if os.name != "nt" else ""), "-w", "start")
        try:
            result = subprocess.run([sys.executable, "run.py"], cwd=d, env=env, stdout=subprocess.PIPE,
                                    encoding="utf8", check=True)
            lines = result.stdout.splitlines()
            for line in lines:
                if line.startswith(("docs_admin_", "PASS docs_admin_")):
                    print(line, flush=True)
            if any(f"PASS {db}" not in lines for db in DATABASES[1:]):
                raise RuntimeError("Відновлення не підтверджено")
            check_logins(folder, env)
        finally:
            pg("pg_ctl", "-D", "db", "-m", "fast", "-w", "stop")
    print("Перевірено три копії та входи трьох користувачів у чотири бази. Тимчасовий сервер зупинено.")


if __name__ == "__main__":
    main()
