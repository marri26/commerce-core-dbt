with

products as (

    select * from {{ ref('stg_thelook__products') }}

),

published_price_changes as (

    select * from {{ ref('product_price_changes') }}
    where change_status = 'published'

),

final as (

    select
        products.product_id,
        products.distribution_center_id,
        products.product_name,
        products.product_brand,
        products.product_category,
        products.product_department,
        products.product_sku,
        coalesce(
            round(
                products.retail_price_amount
                * (1 + cast(published_price_changes.price_change_pct as numeric) / 100),
                2
            ),
            products.retail_price_amount
        ) as retail_price_amount

    from products
    left join published_price_changes
        on products.product_id = published_price_changes.product_id

)

select * from final
