with

source as (

    select * from {{ source('thelook', 'inventory_items') }}

),

renamed as (

    select
        id as inventory_item_id,
        product_id,
        product_distribution_center_id as distribution_center_id,
        cast(cost as numeric) as cost_amount,
        created_at as received_at,
        sold_at

    from source

)

select * from renamed
