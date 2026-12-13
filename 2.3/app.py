import sqlite3
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
DB = ROOT / "database.db"


def connect():
    db = sqlite3.connect(DB)
    db.execute("PRAGMA foreign_keys=ON")
    if not db.execute("SELECT 1 FROM sqlite_master WHERE name='incidents'").fetchone():
        for script in ("schema.sql", "data.sql"):
            db.executescript((ROOT / script).read_text(encoding="utf8"))
    db.create_function("fold", 1, str.casefold)
    return db


def status(risk):
    return "WARNING" if risk > 70 else "OK"


def search(query=""):
    db = connect()
    try:
        rows = db.execute("""
            SELECT i.id,k.name,u.name,r.name,i.risk FROM incidents i
            JOIN kinds k ON k.id=i.kind_id JOIN units u ON u.id=i.unit_id
            JOIN regions r ON r.id=u.region_id
            WHERE instr(fold(k.name || ' ' || u.name || ' ' || r.name),?)>0
            ORDER BY i.risk DESC,i.id""", (query.strip().casefold(),))
        return [(*row, status(row[-1])) for row in rows]
    finally:
        db.close()


if __name__ == "__main__":
    db = connect()
    print("Підключено до SQLite", db.execute("SELECT sqlite_version()").fetchone()[0])
    db.close()
    for record in search(" ".join(sys.argv[1:])):
        print(*record, sep=" | ")
