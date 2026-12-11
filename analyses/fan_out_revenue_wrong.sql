-- Deliberately wrong: joins item grain to payment grain on order_id.
-- Kept as evidence for docs/data-model.md (B4 fan-out trap).
with

order_items as (

    select * from {{ ref('stg_thelook__order_items') }}

),

payments as (

    select * from {{ ref('int_payments__derived_from_order_items') }}

),

joined as (

    select
        order_items.order_item_id,
        order_items.sale_price_amount,
        payments.payment_amount

    from order_items
    inner join payments
        on order_items.order_id = payments.order_id

)

select
    (select count(*) from order_items) as item_rows_in,
    count(*) as joined_rows_out,
    count(distinct joined.order_item_id) as distinct_items_after_join,
    (select sum(order_items.sale_price_amount) from order_items) as true_item_revenue,
    sum(joined.sale_price_amount) as item_revenue_after_join,
    (select sum(payments.payment_amount) from payments) as true_net_cash,
    sum(joined.payment_amount) as net_cash_after_join

from joined
