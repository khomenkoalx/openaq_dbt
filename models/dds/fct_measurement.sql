{{ config(
    materialized='incremental',
    schema='dds',
    engine='ReplacingMergeTree(create_dtm)',
    order_by=('id_sensor', 'dt_start'),
    incremental_strategy='append'
) }}

with processed_data as (
    select
        sensor_id as id_sensor,
        CAST(start_dt AS DateTime64(3, 'UTC')) as dt_start,
        CAST(end_dt AS DateTime64(3, 'UTC')) as dt_end,
        max(value) as value,
        max(create_dtm) as max_create_dtm
    from {{ source('ods', 'openaq_data') }}
    
    {% if is_incremental() %}
    where create_dtm > (select max(create_dtm) from {{ this }})
    {% endif %}

    group by id_sensor, dt_start, dt_end
)

select
    dt_start,
    dt_end,
    id_sensor,
    value,
    max_create_dtm as create_dtm
from processed_data
