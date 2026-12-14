-- One row per break. A trade can carry more than one break type.
{% set tol = var('price_tolerance') %}
with pairs as (select * from {{ ref('int_trade_pairs') }}),
breaks as (
    select trade_id, 'missing_in_back_office' as break_type, fo_quantity * fo_price as exposure
    from pairs where not in_back_office
    union all
    select trade_id, 'missing_in_front_office', bo_quantity * bo_price
    from pairs where not in_front_office
    union all
    select trade_id, 'quantity_mismatch', abs(fo_quantity - bo_quantity) * fo_price
    from pairs where in_front_office and in_back_office and fo_quantity <> bo_quantity
    union all
    select trade_id, 'price_mismatch', abs(fo_price - bo_price) * fo_quantity
    from pairs where in_front_office and in_back_office
      and abs(fo_price - bo_price) / nullif(fo_price, 0) > {{ tol }}
    union all
    select trade_id, 'settle_date_mismatch', fo_quantity * fo_price
    from pairs where in_front_office and in_back_office and fo_settle_date <> bo_settle_date
    union all
    select trade_id, 'counterparty_mismatch', fo_quantity * fo_price
    from pairs where in_front_office and in_back_office
      and coalesce(fo_counterparty, '?') <> coalesce(bo_counterparty, '?')
)
select
    b.trade_id,
    b.break_type,
    round(b.exposure, 2) as exposure_usd,
    coalesce(p.fo_trade_date, p.bo_trade_date) as trade_date,
    date_diff('day', coalesce(p.fo_trade_date, p.bo_trade_date), date '{{ var("as_of_date") }}') as age_days,
    case
        when date_diff('day', coalesce(p.fo_trade_date, p.bo_trade_date), date '{{ var("as_of_date") }}') <= 3 then '0-3 days'
        when date_diff('day', coalesce(p.fo_trade_date, p.bo_trade_date), date '{{ var("as_of_date") }}') <= 10 then '4-10 days'
        else '10+ days'
    end as age_bucket
from breaks b
join pairs p using (trade_id)
