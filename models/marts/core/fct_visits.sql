{{
    config(
        materialized='table'
    )
}}

/*
    Central fact table for store visits.
    Grain: one row per visit event.
    Quality-flagged rows are kept — downstream consumers
    can filter using the is_* flags as needed.
*/

select
    visit_id,
    user_id,
    store_id,
    visit_date,
    visit_timestamp,
    duration_seconds,
    hour_of_day,
    time_of_day_bucket,

    is_missing_user,
    is_missing_store,
    is_missing_category,
    is_invalid_duration
    --is_outlier_duration

from {{ ref('stg_store_visits') }}
