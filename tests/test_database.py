from pathlib import Path
import sqlite3
ROOT=Path(__file__).resolve().parents[1]
with sqlite3.connect(ROOT/'data/raw/marketplace.db') as c:
    assert c.execute('PRAGMA foreign_key_check').fetchall()==[]
    assert c.execute('SELECT COUNT(*) FROM orders').fetchone()[0]==20000
    assert c.execute('SELECT COUNT(*) FROM delivery_events').fetchone()[0]>=200000
print('database checks passed')
