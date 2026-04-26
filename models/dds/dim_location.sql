{{ config(
    materialized='incremental',
    schema='dds',
    engine='ReplacingMergeTree(create_dtm)',
    order_by='id_location',
    incremental_strategy='append'
) }}

with raw_locations as (
    select
        location_id as id_location, 
        location_name,
        location_locality,
        location_country,
        max(create_dtm) as max_create_dtm 
    from {{ source('ods', 'openaq_data') }}
    
    {% if is_incremental() %}
    where create_dtm > (select max(create_dtm) from {{ this }})
      and location_id not in (select id_location from {{ this }})
    {% endif %}
    
    group by 
        id_location,
        location_name,
        location_locality,
        location_country
)

select
    id_location,
    location_name,
    location_locality,
    location_country,
    max_create_dtm as create_dtm
from raw_locations
