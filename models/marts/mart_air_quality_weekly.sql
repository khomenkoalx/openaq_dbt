{{ config(
    materialized='incremental',
    schema='marts',
    engine='MergeTree()',
    order_by=('year', 'week_number', 'id_sensor', 'id_location'),
    incremental_strategy='delete+insert',
    unique_key=['year', 'week_number', 'id_location', 'parameter_name']
) }}

with 
{% if is_incremental() %}
affected_weeks as (
    select distinct 
        dc.year, 
        dc.week_number
    from {{ ref('fct_measurement') }} fm
    join {{ ref('dim_date') }} dc on toStartOfInterval(fm.dt_start, INTERVAL 30 MINUTE) = dc.dt
    where fm.create_dtm > (select max(max_create_dtm) from {{ this }})
),
{% endif %}

filtered_measurements as (
    select 
        id_sensor,
        dt_start,
        argMax(value, create_dtm) as actual_value, 
        max(create_dtm) as max_create_dtm
    from {{ ref('fct_measurement') }}
    where value >= 0
    group by id_sensor, dt_start
),

joined_data as (
    select
        dc.year as year,
        dc.month as month,
        dc.week_number as week_number,
        fm.actual_value as value,
        fm.max_create_dtm as create_dtm,
        ds.parameter_name as parameter_name,
        ds.id_sensor as id_sensor,
        dl.id_location as id_location,
        dl.location_name as location_name,
        dl.location_locality as location_locality,
        dl.location_country as location_country
    from {{ ref('dim_date') }} dc
    inner join filtered_measurements fm 
        on toStartOfInterval(fm.dt_start, INTERVAL 30 MINUTE) = dc.dt
    left join {{ ref('dim_sensor') }} ds 
        on fm.id_sensor = ds.id_sensor
    left join {{ ref('dim_location') }} dl 
        on ds.id_location = dl.id_location
    
    {% if is_incremental() %}
    where (dc.year, dc.week_number) in (select year, week_number from affected_weeks)
    {% endif %}
)

select
    jd.year,
    jd.month,
    jd.week_number,
    jd.id_sensor,
    jd.id_location,
    jd.location_name,
    jd.location_locality,
    jd.location_country,
    jd.parameter_name,
    avg(jd.value) as avg_value,
    max(jd.value) as max_value,
    min(jd.value) as min_value,
    countIf(jd.value, jd.value > 0) as measurements_count,
    max(jd.create_dtm) as max_create_dtm
from joined_data jd
where 
    jd.id_location != 0 
    and jd.parameter_name != ''
group by 
    jd.year, 
    jd.month, 
    jd.week_number, 
    jd.id_sensor,
    jd.id_location, 
    jd.location_name, 
    jd.location_locality,
    jd.location_country, 
    jd.parameter_name
