-- Custodian / back-office feed. Counterparty codes are translated to front-office codes
-- through the mapping seed, so both sides can be compared on the same keys.
select
    b.trade_id,
    upper(trim(b.isin))            as isin,
    upper(b.side)                  as side,
    cast(b.quantity as bigint)     as quantity,
    cast(b.price as decimal(18,4)) as price,
    b.trade_date,
    b.settle_date,
    m.fo_code                      as counterparty_code
from {{ ref('back_office_trades') }} b
left join {{ ref('counterparty_map') }} m on m.bo_code = b.counterparty
