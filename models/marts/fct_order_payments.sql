-- grain: one row per payment (one charge per order; one refund per cancelled or returned item)
-- key:   payment_id = hash(order_id, payment_type, order_item_id)

with

payments as (

    select * from {{ ref('int_payments__derived_from_order_items') }}

),

orders as (

    select * from {{ ref('stg_thelook__orders') }}

),

final as (

    select
        payments.payment_id,
        payments.order_id,
        orders.user_id,
        payments.order_item_id,
        payments.payment_type,
        payments.paid_at,
        date(payments.paid_at) as paid_date,
        payments.payment_amount

    from payments
    left join orders
        on payments.order_id = orders.order_id

)

select * from final
