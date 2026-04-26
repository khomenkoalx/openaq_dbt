{{ config(
    materialized='table',
    schema='dds',
    engine='MergeTree()',
    order_by='dt'
) }}

with bounds as (
    select 
        min(toStartOfHour(CAST(start_dt AS DateTime64(3, 'UTC')))) as min_t,
        max(toStartOfHour(CAST(start_dt AS DateTime64(3, 'UTC')))) as max_t
    from {{ source('ods', 'openaq_data') }}
),

time_series as (
    select 
        arrayJoin(
            arrayMap(
                x -> toDateTime64(min_t + (x * 1800), 3, 'UTC'), 
                range(0, toUInt32((max_t - min_t) / 1800) + 1)
            )
        ) as dt
    from bounds
)

select
    dt,
    toDate(dt) as date,
    toYear(dt) as year,
    toMonth(dt) as month,
    toDayOfMonth(dt) as day,
    toHour(dt) as hour,
    toMinute(dt) as minute,
    toSecond(dt) as second,
    toISOWeek(dt) as week_number,
    toDayOfWeek(dt) as day_of_week,
    now() as create_dtm
from time_series
