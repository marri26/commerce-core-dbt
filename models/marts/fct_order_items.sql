-- grain: one row per order item
-- key:   order_item_id

with

order_items as (

    select * from {{ ref('stg_thelook__order_items') }}

),

inventory_items as (

    select * from {{ ref('stg_thelook__inventory_items') }}

),

final as (

    select
        order_items.order_item_id,
        order_items.order_id,
        order_items.user_id,
        order_items.product_id,
        order_items.inventory_item_id,
        inventory_items.distribution_center_id,
        order_items.order_item_status,
        order_items.ordered_at,
        date(order_items.ordered_at) as ordered_date,
        order_items.shipped_at,
        order_items.delivered_at,
        order_items.returned_at,
        order_items.sale_price_amount,
        inventory_items.cost_amount as unit_cost_amount,
        order_items.sale_price_amount - inventory_items.cost_amount as gross_margin_amount,
        order_items.order_item_status = 'cancelled' as is_cancelled,
        order_items.order_item_status = 'returned' as is_returned

    from order_items
    left join inventory_items
        on order_items.inventory_item_id = inventory_items.inventory_item_id

)

select * from final
