{{
    config(
        materialized='view'
    )
}}

/*
    Answers: "What does a typical user journey look like?"
    User-level metrics covering frequency, recency, and store diversity.
*/

with visit_stats as (

    select
        f.user_id,
        count(*)                                as total_visits,
        count(distinct f.store_id)              as stores_visited,
        count(distinct s.store_category)        as categories_explored,
        count(distinct s.city)                  as cities_visited,
        min(f.visit_date)                       as first_visit_date,
        max(f.visit_date)                       as last_visit_date,
        datediff(max(f.visit_date), min(f.visit_date))
                                                as active_span_days,
        datediff(current_date(), max(f.visit_date))
                                                as days_since_last_visit,
        round(avg(f.duration_seconds), 1)       as avg_duration_s,
            round(
            count(*) 
            / 
                 count(*)  / (datediff(max(f.visit_date), min(f.visit_date)) + 1)
            
            ,
            1
        )                                       as visits_per_day

    from {{ ref('fct_visits') }}  f
    join {{ ref('dim_stores') }}  s using (store_id)

    where f.user_id is not null
      and not f.is_invalid_duration

    group by f.user_id

)

select
    *,
    case
        when total_visits >= 10 and days_since_last_visit <= 7  then 'power_user'
        when total_visits >= 5  and days_since_last_visit <= 14 then 'regular'
        when total_visits >= 2  and days_since_last_visit <= 30 then 'casual'
        when days_since_last_visit > 30                         then 'dormant'
        else 'new'
    end as user_segment

from visit_stats
