"""Compare the breaks dbt found with the breaks the seed generator injected."""
import json
import sys
from pathlib import Path

import duckdb

root = Path(__file__).resolve().parents[1]
expected = json.loads((root / "seeds" / "injected_breaks.json").read_text())
con = duckdb.connect(str(root / "recon.duckdb"), read_only=True)
found = dict(con.execute("select break_type, count(*) from fct_reconciliation_breaks group by 1").fetchall())
ok = True
for k, v in expected.items():
    status = "OK " if found.get(k, 0) == v else "BAD"
    ok &= status == "OK "
    print(f"{status} {k:<26} injected={v:<4} found={found.get(k, 0)}")
extra = {k: v for k, v in found.items() if k not in expected}
if extra:
    print("unexpected:", extra)
    ok = False
sys.exit(0 if ok else 1)
