{{
    config(
        materialized='table'
    )
}}

/*
    Date dimension generated dynamically from the observed visit date range.
    Provides calendar attributes for time-based analytics.
*/

with date_range as (

    select
        min(visit_date) as min_date,
        max(visit_date) as max_date
    from {{ ref('stg_store_visits') }}

),

date_spine as (

    select explode(sequence(min_date, max_date, interval 1 day)) as date_day
    from date_range

)

select
    date_day,
    year(date_day)                      as year,
    quarter(date_day)                   as quarter,
    month(date_day)                     as month_number,
    day(date_day)                       as day_of_month,
    dayofweek(date_day)                 as day_of_week_num,
    date_format(date_day, 'EEEE')       as day_name,
    date_format(date_day, 'MMMM')       as month_name,
    weekofyear(date_day)                as week_of_year,
    dayofweek(date_day) in (1, 7)       as is_weekend
from date_spine
