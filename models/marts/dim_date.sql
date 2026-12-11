with

date_spine as (

    {{ dbt_utils.date_spine(
        datepart="day",
        start_date="cast('2019-01-01' as date)",
        end_date="cast('2028-01-01' as date)"
    ) }}

),

days as (

    select cast(date_day as date) as date_day
    from date_spine

),

fiscal_periods as (

    select * from {{ ref('fiscal_periods') }}

),

calendar as (

    select
        date_day,
        extract(year from date_day) as calendar_year,
        extract(quarter from date_day) as calendar_quarter,
        extract(month from date_day) as calendar_month_number,
        format_date('%B', date_day) as calendar_month_name,
        date_trunc(date_day, month) as month_start_date,
        date_trunc(date_day, isoweek) as week_start_date,
        extract(dayofweek from date_day) as day_of_week_number,
        format_date('%A', date_day) as day_of_week_name,
        extract(dayofweek from date_day) in (1, 7) as is_weekend

    from days

),

final as (

    select
        calendar.*,
        fiscal_periods.fiscal_year,
        fiscal_periods.fiscal_quarter,
        fiscal_periods.fiscal_month_number,
        fiscal_periods.fiscal_period_label

    from calendar
    left join fiscal_periods
        on calendar.month_start_date = fiscal_periods.month_start_date

)

select * from final
