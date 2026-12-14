-- Front-office bookings, typed and standardised.
select
    trade_id,
    upper(trim(isin))            as isin,
    upper(side)                  as side,
    cast(quantity as bigint)     as quantity,
    cast(price as decimal(18,4)) as price,
    trade_date,
    settle_date,
    counterparty                 as counterparty_code
from {{ ref('front_office_trades') }}
