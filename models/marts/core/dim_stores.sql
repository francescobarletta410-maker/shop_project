{{
    config(
        materialized='table'
    )
}}

/*
    Store dimension derived from visit data.
    Resolves potential inconsistencies by taking the most recent
    non-null category/city combination per store.
*/

with ranked_store_data as (

    select
        store_id,
        store_category,
        city,
        row_number() over (
            partition by store_id
            order by
                case when store_category is not null and city is not null then 0 else 1 end,
                visit_timestamp desc
        ) as recency_rank
    from {{ ref('stg_store_visits') }}
    where store_id is not null

)

select
    store_id,
    coalesce(store_category, 'unknown') as store_category,
    coalesce(city, 'unknown')           as city
from ranked_store_data
where recency_rank = 1
