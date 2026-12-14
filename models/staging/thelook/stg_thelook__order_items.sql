with

source as (

    select * from {{ source('thelook', 'order_items') }}

),

renamed as (

    select
        id as order_item_id,
        order_id,
        user_id,
        product_id,
        inventory_item_id,
        lower(status) as order_item_status,
        round(cast(sale_price as numeric), 2) as sale_price_amount,
        created_at as item_created_at,
        shipped_at,
        delivered_at,
        returned_at

    from source

)

select * from renamed
