{{
    config(
        materialized='view'
    )
}}

/*
    Answers: "Which stores or categories are most visited in a given period?"
    Monthly aggregation of visit metrics per store.
*/

select
    s.store_id,
    s.store_category,
    s.city,
    date_trunc('month', f.visit_date)       as visit_month,
    count(*)                                 as total_visits,
    count(distinct f.user_id)                as unique_visitors,
    round(avg(f.duration_seconds), 1)        as avg_duration_s,
    sum(f.duration_seconds)                  as total_duration_s,
    round(
        count(*) * 1.0
        / nullif(count(distinct f.user_id), 0),
        2
    )                                        as visits_per_user

from {{ ref('fct_visits') }}  f
join {{ ref('dim_stores') }}  s using (store_id)

where not f.is_invalid_duration

group by
    s.store_id,
    s.store_category,
    s.city,
    date_trunc('month', f.visit_date)
