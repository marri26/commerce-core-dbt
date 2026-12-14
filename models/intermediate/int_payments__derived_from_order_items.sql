with

order_items as (

    select * from {{ ref('stg_thelook__order_items') }}

),

orders as (

    select * from {{ ref('stg_thelook__orders') }}

),

basket_totals as (

    select
        order_id,
        sum(sale_price_amount) as basket_amount

    from order_items
    group by order_id

),

charges as (

    select
        basket_totals.order_id,
        cast(null as int64) as order_item_id,
        'charge' as payment_type,
        orders.ordered_at as paid_at,
        basket_totals.basket_amount as payment_amount

    from basket_totals
    inner join orders
        on basket_totals.order_id = orders.order_id

),

refunds as (

    select
        order_items.order_id,
        order_items.order_item_id,
        'refund' as payment_type,
        coalesce(order_items.returned_at, orders.ordered_at) as paid_at,
        -order_items.sale_price_amount as payment_amount

    from order_items
    inner join orders
        on order_items.order_id = orders.order_id
    where order_items.order_item_status in ('cancelled', 'returned')

),

payment_events as (

    select * from charges
    union all
    select * from refunds

),

final as (

    select
        {{ dbt_utils.generate_surrogate_key(['order_id', 'payment_type', 'order_item_id']) }} as payment_id,
        order_id,
        order_item_id,
        payment_type,
        paid_at,
        payment_amount

    from payment_events

)

select * from final
