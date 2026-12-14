-- grain: one row per product version (SCD2)
-- key:   product_version_key = hash(product_id, dbt_valid_from)

with

product_snapshot as (

    select * from {{ ref('snap_products') }}

),

versions as (

    select
        {{ dbt_utils.generate_surrogate_key(['product_id', 'dbt_valid_from']) }} as product_version_key,
        product_id,
        distribution_center_id,
        product_name,
        product_brand,
        product_category,
        product_department,
        product_sku,
        retail_price_amount,
        cost_amount,
        case
            when row_number() over (partition by product_id order by dbt_valid_from) = 1
                then timestamp('1900-01-01')
            else dbt_valid_from
        end as valid_from,
        dbt_valid_to as valid_to,
        dbt_valid_to = timestamp('9999-12-31') as is_current

    from product_snapshot

)

select * from versions
