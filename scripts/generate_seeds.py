"""Write synthetic front-office and back-office trade files into seeds/ (all made up).

The front office books trades; the back office (custodian feed) should show
the same trades. Known breaks are injected so the dbt models have something
to find: missing trades, quantity and price mismatches, wrong settle dates,
and a counterparty mapping that changed.
"""
import csv
import json
import random
from datetime import date, timedelta
from pathlib import Path

SEEDS = Path(__file__).resolve().parents[1] / "seeds"
rng = random.Random(21)
ISINS = [f"US{rng.randint(10**8, 10**9 - 1)}{d}" for d in range(60)]
CPTY = {f"CP{i:03d}": f"BRK-{i:03d}" for i in range(1, 41)}   # FO code -> BO code
start = date(2026, 11, 2)

fo, bo = [], []
for i in range(1, 8001):
    td = start + timedelta(days=rng.randint(0, 27))
    while td.weekday() > 4:
        td += timedelta(days=1)
    sd = td + timedelta(days=1)  # T+1
    while sd.weekday() > 4:
        sd += timedelta(days=1)
    cp = rng.choice(list(CPTY))
    t = {"trade_id": f"T{i:06d}", "isin": rng.choice(ISINS), "side": rng.choice(["BUY", "SELL"]),
         "quantity": rng.choice([100, 250, 500, 1000, 2500, 5000]), "price": round(rng.uniform(10, 450), 4),
         "trade_date": td.isoformat(), "settle_date": sd.isoformat(), "counterparty": cp}
    fo.append(t)
    bo.append({**t, "counterparty": CPTY[cp]})

idx = list(range(len(bo)))
rng.shuffle(idx)
take = lambda k: [idx.pop() for _ in range(k)]  # noqa: E731
expected = {}
for i in take(18):
    bo[i] = None
expected["missing_in_back_office"] = 18
for i in take(14):
    bo[i]["quantity"] = bo[i]["quantity"] // 2
expected["quantity_mismatch"] = 14
for i in take(11):
    bo[i]["price"] = round(bo[i]["price"] * 1.01, 4)
expected["price_mismatch"] = 11
for i in take(9):
    bo[i]["settle_date"] = (date.fromisoformat(bo[i]["settle_date"]) + timedelta(days=2)).isoformat()
expected["settle_date_mismatch"] = 9
bo = [b for b in bo if b]
for k in range(6):  # back-office trades with no front-office booking
    bo.append({**bo[k], "trade_id": f"X{k:06d}"})
expected["missing_in_front_office"] = 6

for name, rows in [("front_office_trades", fo), ("back_office_trades", bo)]:
    with open(SEEDS / f"{name}.csv", "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=list(rows[0]))
        w.writeheader()
        w.writerows(rows)
with open(SEEDS / "counterparty_map.csv", "w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["fo_code", "bo_code"])
    w.writerows(CPTY.items())
(SEEDS / "injected_breaks.json").write_text(json.dumps(expected, indent=2))
print(f"front={len(fo)} back={len(bo)} injected={expected}")
