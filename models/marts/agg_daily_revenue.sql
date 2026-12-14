{{
    config(
        materialized='incremental',
        incremental_strategy='insert_overwrite',
        partition_by={'field': 'ordered_date', 'data_type': 'date', 'granularity': 'day'},
        on_schema_change='fail'
    )
}}

-- grain: one row per order date (UTC)
-- key:   ordered_date

with

order_items as (

    select * from {{ ref('fct_order_items') }}

    {% if is_incremental() %}
        where ordered_date >= date_sub(current_date(), interval 30 day)
    {% else %}
        where ordered_date >= '1900-01-01'
    {% endif %}

),

daily as (

    select
        ordered_date,
        count(distinct order_id) as orders_count,
        count(*) as items_count,
        sum(sale_price_amount) as gross_revenue_amount,
        sum(case when not is_cancelled then sale_price_amount else 0 end) as booked_revenue_amount,
        sum(case when not is_cancelled and not is_returned then sale_price_amount else 0 end) as net_revenue_amount,
        sum(case when not is_cancelled and not is_returned then gross_margin_amount else 0 end)
            as net_gross_margin_amount

    from order_items
    group by ordered_date

)

select * from daily
