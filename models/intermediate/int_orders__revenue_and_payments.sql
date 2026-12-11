with

order_items as (

    select * from {{ ref('stg_thelook__order_items') }}

),

payments as (

    select * from {{ ref('int_payments__derived_from_order_items') }}

),

items_per_order as (

    select
        order_id,
        count(*) as item_count,
        sum(sale_price_amount) as item_revenue_amount

    from order_items
    group by order_id

),

payments_per_order as (

    select
        order_id,
        count(*) as payment_count,
        sum(case when payment_type = 'charge' then payment_amount else 0 end) as charged_amount,
        sum(case when payment_type = 'refund' then payment_amount else 0 end) as refunded_amount,
        sum(payment_amount) as net_paid_amount

    from payments
    group by order_id

),

final as (

    select
        items_per_order.order_id,
        items_per_order.item_count,
        items_per_order.item_revenue_amount,
        payments_per_order.payment_count,
        payments_per_order.charged_amount,
        payments_per_order.refunded_amount,
        payments_per_order.net_paid_amount

    from items_per_order
    left join payments_per_order
        on items_per_order.order_id = payments_per_order.order_id

)

select * from final
