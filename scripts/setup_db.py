"""SQL 두 파일을 순서대로 실행하는 보조 도구. 기존 DB는 덮어쓰지 않습니다."""
from pathlib import Path
import argparse
import sqlite3
ROOT = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser()
parser.add_argument("path", nargs="?", default="practice.db")
args = parser.parse_args()
path = Path(args.path)
# 배타적 생성으로 기존 학습 데이터를 보호한다.
with path.open("xb"):
    pass
try:
    with sqlite3.connect(path) as db:
        db.execute("PRAGMA foreign_keys = ON")
        for name in ("schema.sql", "seed.sql"):
            db.executescript((ROOT / name).read_text(encoding="utf-8"))
    print(f"Created: {path.resolve()}")
finally:
    if "db" in locals():
        db.close()
