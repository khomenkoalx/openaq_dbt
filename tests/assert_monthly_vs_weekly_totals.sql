select 
    (select sum(total_measurements) from {{ ref('mart_air_quality_monthly') }}) as monthly_total,
    (select sum(measurements_count) from {{ ref('mart_air_quality_weekly') }}) as weekly_total
where monthly_total != weekly_total