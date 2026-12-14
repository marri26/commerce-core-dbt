-- grain: one row per country, state and city
-- key:   geography_key = hash(country, state, city)

with

users as (

    select * from {{ ref('stg_thelook__users') }}

),

country_regions as (

    select * from {{ ref('country_regions') }}

),

locations as (

    select distinct
        country,
        state,
        city

    from users

),

final as (

    select
        {{ dbt_utils.generate_surrogate_key(['locations.country', 'locations.state', 'locations.city']) }}
            as geography_key,
        locations.city,
        locations.state,
        locations.country,
        country_regions.region

    from locations
    left join country_regions
        on locations.country = country_regions.country

)

select * from final
