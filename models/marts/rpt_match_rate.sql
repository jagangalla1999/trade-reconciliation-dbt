-- Headline KPI: share of front-office trades that match the back office exactly.
with pairs as (select * from {{ ref('int_trade_pairs') }}),
broken as (select distinct trade_id from {{ ref('fct_reconciliation_breaks') }})
select
    count(*) filter (where in_front_office)                                         as front_office_trades,
    count(*) filter (where in_front_office and trade_id not in (select trade_id from broken)) as clean_matches,
    round(100.0 * count(*) filter (where in_front_office and trade_id not in (select trade_id from broken))
          / count(*) filter (where in_front_office), 2)                             as match_rate_pct
from pairs
