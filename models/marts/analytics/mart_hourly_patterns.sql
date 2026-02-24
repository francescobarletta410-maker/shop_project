{{
    config(
        materialized='view'
    )
}}

/*
    Answers: "How does visit behavior differ across cities or time of day?"
    City × hour aggregation revealing temporal patterns.
*/

select
    s.city,
    s.store_category,
    f.hour_of_day,
    f.time_of_day_bucket,
    d.day_name,
    d.is_weekend,

    count(*)                                as total_visits,
    count(distinct f.user_id)               as unique_visitors,
    count(distinct f.store_id)              as stores_visited,
    round(avg(f.duration_seconds), 1)       as avg_duration_s

from {{ ref('fct_visits') }}  f
join {{ ref('dim_stores') }}  s using (store_id)
join {{ ref('dim_dates') }}   d on f.visit_date = d.date_day

where not f.is_invalid_duration

group by
    s.city,
    s.store_category,
    f.hour_of_day,
    f.time_of_day_bucket,
    d.day_name,
    d.is_weekend
