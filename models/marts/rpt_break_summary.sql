-- Daily control report: how many breaks, how much money, how old.
select
    break_type,
    count(*)                         as breaks,
    round(sum(exposure_usd), 0)      as exposure_usd,
    count(*) filter (where age_bucket = '10+ days') as aged_over_10_days
from {{ ref('fct_reconciliation_breaks') }}
group by 1
order by exposure_usd desc
