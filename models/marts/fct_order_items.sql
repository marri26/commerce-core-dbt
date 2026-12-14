{% set merge_window_days = 30 %}

{{
    config(
        materialized='incremental',
        unique_key='order_item_id',
        incremental_strategy='merge',
        on_schema_change='fail',
        partition_by={'field': 'ordered_date', 'data_type': 'date', 'granularity': 'month'},
        cluster_by=['product_id', 'user_id'],
        require_partition_filter=true,
        incremental_predicates=[
            "DBT_INTERNAL_DEST.ordered_date >= date_sub(current_date(), interval "
            ~ merge_window_days ~ " day)"
        ]
    )
}}

-- grain: one row per order item
-- key:   order_item_id

with

order_items as (

    select * from {{ ref('stg_thelook__order_items') }}

),

inventory_items as (

    select * from {{ ref('stg_thelook__inventory_items') }}

),

orders as (

    select * from {{ ref('stg_thelook__orders') }}

),

joined as (

    select
        order_items.order_item_id,
        order_items.order_id,
        order_items.user_id,
        order_items.product_id,
        order_items.inventory_item_id,
        inventory_items.distribution_center_id,
        order_items.order_item_status,
        orders.ordered_at,
        date(orders.ordered_at) as ordered_date,
        order_items.item_created_at,
        order_items.shipped_at,
        order_items.delivered_at,
        order_items.returned_at,
        greatest(
            orders.ordered_at,
            order_items.item_created_at,
            coalesce(order_items.shipped_at, orders.ordered_at),
            coalesce(order_items.delivered_at, orders.ordered_at),
            coalesce(order_items.returned_at, orders.ordered_at)
        ) as last_event_at,
        order_items.sale_price_amount,
        inventory_items.cost_amount as unit_cost_amount,
        order_items.sale_price_amount - inventory_items.cost_amount as gross_margin_amount,
        order_items.order_item_status = 'cancelled' as is_cancelled,
        order_items.order_item_status = 'returned' as is_returned

    from order_items
    left join inventory_items
        on order_items.inventory_item_id = inventory_items.inventory_item_id
    left join orders
        on order_items.order_id = orders.order_id

),

final as (

    select * from joined

    {% if is_incremental() %}
        where
            joined.ordered_date >= date_sub(current_date(), interval {{ merge_window_days }} day)
            and joined.last_event_at >= (
                select timestamp_sub(least(max(existing_rows.last_event_at), current_timestamp()), interval 3 day)
                from {{ this }} as existing_rows
                where existing_rows.ordered_date >= date_sub(current_date(), interval {{ merge_window_days }} day)
            )
    {% endif %}

)

select * from final
