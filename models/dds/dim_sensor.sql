{{ config(
    materialized='incremental',
    schema='dds',
    engine='ReplacingMergeTree(create_dtm)',
    order_by=('id_sensor', 'id_location'),
    incremental_strategy='append'
) }}

with raw_sensors as (
    select
        sensor_id as id_sensor, 
        location_id as id_location,
        parameter_name,
        max(create_dtm) as max_create_dtm 
    from {{ source('ods', 'openaq_data') }}
    
    {% if is_incremental() %}
    where create_dtm > (select max(create_dtm) from {{ this }})
      and sensor_id not in (select id_sensor from {{ this }})
    {% endif %}
    
    group by 
        id_sensor,
        id_location,
        parameter_name
)

select
    id_sensor,
    id_location,
    parameter_name,
    max_create_dtm as create_dtm
from raw_sensors
