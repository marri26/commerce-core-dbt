with

source as (

    select * from {{ source('thelook', 'products') }}

),

renamed as (

    select
        id as product_id,
        distribution_center_id,
        name as product_name,
        brand as product_brand,
        category as product_category,
        department as product_department,
        sku as product_sku,
        round(cast(retail_price as numeric), 2) as retail_price_amount,
        cast(cost as numeric) as cost_amount

    from source

)

select * from renamed
