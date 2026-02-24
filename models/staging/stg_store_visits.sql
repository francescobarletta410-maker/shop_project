{{
    config(
        materialized='view'
    )
}}

/*
    Staging model for store visits.
    Reads from the raw table loaded by the Python notebook, applies:
      - Deduplication on visit_id
      - Standardization of city (title case) and category (lowercase)
      - Type casting and derived time fields
      - Data quality flags (kept for downstream filtering decisions)
*/

with raw_visits as (

    select * from {{ source('raw', 'raw_store_visits') }}

),

deduplicated as (

    select
        *,
        row_number() over (
            partition by visit_id
            order by `timestamp`
        ) as _dedup_rank
    from raw_visits
    where visit_id is not null

),

cleaned as (

    select
        visit_id,
        nullif(trim(user_id), '')                           as user_id,
        nullif(trim(store_id), '')                          as store_id,
        lower(nullif(trim(store_cat), ''))                  as store_category,
        initcap(trim(city))                                 as city,
        cast(`timestamp` as timestamp)                      as visit_timestamp,
        cast(duration_s as int)                             as duration_seconds,

        -- Derived time fields
        date(cast(`timestamp` as timestamp))                as visit_date,
        hour(cast(`timestamp` as timestamp))                as hour_of_day,
        case
            when hour(cast(`timestamp` as timestamp)) between 6  and 11 then 'morning'
            when hour(cast(`timestamp` as timestamp)) between 12 and 17 then 'afternoon'
            when hour(cast(`timestamp` as timestamp)) between 18 and 22 then 'evening'
            else 'night'
        end                                                 as time_of_day_bucket,

        -- Data quality flags — kept so downstream consumers can decide filtering
        (user_id is null or trim(user_id) = '')             as is_missing_user,
        (store_id is null or trim(store_id) = '')           as is_missing_store,
        (store_cat is null or trim(store_cat) = '')         as is_missing_category,
        (duration_s is null or cast(duration_s as int) <= 0) as is_invalid_duration
        --(cast(duration_s as int) > 3600)                    as is_outlier_duration

    from deduplicated
    where _dedup_rank = 1

)

select * from cleaned
