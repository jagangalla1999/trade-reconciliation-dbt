-- Control check: every trade on either side must appear exactly once in the paired view.
-- Returns rows (= test failure) if counts don't add up.
with s as (
    select
        (select count(*) from {{ ref('int_trade_pairs') }}) as paired,
        (select count(distinct trade_id) from (
            select trade_id from {{ ref('stg_front_office_trades') }}
            union select trade_id from {{ ref('stg_back_office_trades') }})) as distinct_ids
)
select * from s where paired <> distinct_ids
