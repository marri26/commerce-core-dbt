with

order_items as (

    select * from {{ ref('stg_thelook__order_items') }}

),

charges as (

    select
        order_id,
        cast(null as int64) as order_item_id,
        'charge' as payment_type,
        min(ordered_at) as paid_at,
        sum(sale_price_amount) as payment_amount

    from order_items
    group by order_id

),

refunds as (

    select
        order_id,
        order_item_id,
        'refund' as payment_type,
        coalesce(returned_at, ordered_at) as paid_at,
        -sale_price_amount as payment_amount

    from order_items
    where order_item_status in ('cancelled', 'returned')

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
