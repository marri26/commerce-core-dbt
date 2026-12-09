with

source as (

    select * from {{ source('thelook', 'users') }}

),

renamed as (

    select
        id as user_id,
        age as user_age,
        lower(gender) as user_gender,
        lower(traffic_source) as traffic_source,
        city,
        state,
        country,
        created_at as signed_up_at

    from source

)

select * from renamed
