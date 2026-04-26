{{ config(
    materialized='incremental',
    schema='marts',
    engine='MergeTree()',
    order_by=('year', 'month', 'id_location'),
    incremental_strategy='delete+insert',
    unique_key=['year', 'month', 'id_location', 'parameter_name']
) }}

with 
{% if is_incremental() %}
affected_months as (
    select distinct 
        year, 
        month
    from {{ ref('mart_air_quality_weekly') }}
    where max_create_dtm > (select max(max_create_dtm) from {{ this }})
),
{% endif %}

source_data as (
    select
        year,
        month,
        id_sensor,
        id_location,
        location_name,
        location_locality,
        location_country,
        parameter_name,
        avg_value,
        max_value,
        min_value,
        measurements_count,
        max_create_dtm
    from {{ ref('mart_air_quality_weekly') }}
    
    {% if is_incremental() %}
    where (year, month) in (select year, month from affected_months)
    {% endif %}
)

select
    year,
    month,
    id_sensor,
    id_location,
    location_name,
    location_locality,
    location_country,
    parameter_name,
    sum(avg_value * measurements_count) / sum(measurements_count) as avg_value,
    max(max_value) as max_value,
    min(min_value) as min_value,
    sum(measurements_count) as total_measurements,
    max(max_create_dtm) as max_create_dtm
from source_data
group by 
    year, 
    month, 
    id_sensor,
    id_location, 
    location_name, 
    location_locality,
    location_country, 
    parameter_name
