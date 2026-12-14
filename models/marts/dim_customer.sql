-- grain: one row per customer version (SCD2 on location; other attributes Type 1)
-- key:   customer_version_key = hash(user_id, dbt_valid_from)

with

customer_snapshot as (

    select * from {{ ref('snap_customers') }}

),

current_users as (

    select * from {{ ref('stg_thelook__users') }}

),

numbered_versions as (

    select
        customer_snapshot.*,
        row_number() over (
            partition by customer_snapshot.user_id
            order by customer_snapshot.dbt_valid_from
        ) as version_number

    from customer_snapshot

),

final as (

    select
        {{ dbt_utils.generate_surrogate_key(['numbered_versions.user_id', 'numbered_versions.dbt_valid_from']) }}
            as customer_version_key,
        numbered_versions.user_id,
        numbered_versions.city,
        numbered_versions.state,
        numbered_versions.country,
        current_users.user_age,
        current_users.user_gender,
        current_users.traffic_source,
        current_users.signed_up_at,
        case
            when numbered_versions.version_number = 1 then timestamp('1900-01-01')
            else numbered_versions.dbt_valid_from
        end as valid_from,
        numbered_versions.dbt_valid_to as valid_to,
        numbered_versions.dbt_valid_to = timestamp('9999-12-31') as is_current

    from numbered_versions
    left join current_users
        on numbered_versions.user_id = current_users.user_id

)

select * from final
