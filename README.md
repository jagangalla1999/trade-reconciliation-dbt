# Trade Reconciliation in dbt

**A dbt project that reconciles front-office trade bookings against the custodian / back-office feed. It finds every break, sizes it in dollars and ages it.** The same control that operations and compliance teams run every morning, built as tested, documented SQL models. All data is synthetic.

## Results on 8,000 trades (synthetic)

| Break type | Breaks | Exposure (USD) | Aged > 10 days |
|---|---:|---:|---:|
| Missing in back office | 18 | 5,904,455 | 12 |
| Settle-date mismatch | 9 | 5,222,934 | 2 |
| Quantity mismatch | 14 | 1,464,208 | 10 |
| Missing in front office | 6 | 643,676 | 5 |
| Price mismatch (> 1 bp) | 11 | 34,325 | 8 |

**Match rate: 99.35%** (7,948 of 8,000 trades clean).

Every injected break is found, with no false positives. `scripts/check_injected.py` proves it after each build.

## Model lineage

```
seeds/front_office_trades ─► stg_front_office_trades ─┐
seeds/back_office_trades ──► stg_back_office_trades ──┼─► int_trade_pairs ─► fct_reconciliation_breaks ─► rpt_break_summary
seeds/counterparty_map ─────┘ (custodian → FO codes)  │                                                 └► rpt_match_rate
```

- **Staging:** types and standardises both feeds, and translates custodian counterparty codes through a mapping table so both sides compare on the same keys.
- **Intermediate:** a full outer join on `trade_id`. Every trade appears once, with front- and back-office values side by side.
- **Marts:**
  - `fct_reconciliation_breaks` holds one row per break, with type, dollar exposure, age and age bucket.
  - The two report models give the morning control view and the headline match rate.
- **Config, not code:** the price tolerance (`price_tolerance`, 1 bp) and the as-of date are dbt `vars`.

## Tests (21, all passing)

- `unique` / `not_null` on trade IDs at every layer.
- `accepted_values` on trade side and break type.
- `not_null` on mapped counterparty codes. This catches a custodian code missing from the mapping table before it turns into false breaks.
- **Custom control test** `assert_every_trade_accounted_for`: the paired view must contain exactly the distinct trades from both feeds, no more and no fewer.

## Run it

```bash
pip install -r requirements.txt
python scripts/generate_seeds.py           # synthetic trades with known breaks
dbt build --profiles-dir .                 # seeds + models + 21 tests
python scripts/check_injected.py           # found vs injected, per break type
```

## Background

At a large bank I built Power BI reporting on trade, position and reconciliation data, and automated data-quality checks that **cut reconciliation breaks by 35%**. This repo shows the modelling side of that work in dbt: clear layers, tested assumptions, and a control you can trust.

**Stack:** dbt Core · DuckDB · SQL · Python
