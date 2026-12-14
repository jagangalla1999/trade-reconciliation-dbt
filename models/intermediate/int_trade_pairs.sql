-- Full outer join of both sides on trade_id: every trade appears once,
-- with front-office (fo_) and back-office (bo_) attributes side by side.
select
    coalesce(f.trade_id, b.trade_id) as trade_id,
    f.trade_id is not null           as in_front_office,
    b.trade_id is not null           as in_back_office,
    f.isin  as fo_isin,  b.isin  as bo_isin,
    f.side  as fo_side,  b.side  as bo_side,
    f.quantity as fo_quantity, b.quantity as bo_quantity,
    f.price as fo_price, b.price as bo_price,
    f.trade_date  as fo_trade_date,  b.trade_date  as bo_trade_date,
    f.settle_date as fo_settle_date, b.settle_date as bo_settle_date,
    f.counterparty_code as fo_counterparty, b.counterparty_code as bo_counterparty
from {{ ref('stg_front_office_trades') }} f
full outer join {{ ref('stg_back_office_trades') }} b using (trade_id)
