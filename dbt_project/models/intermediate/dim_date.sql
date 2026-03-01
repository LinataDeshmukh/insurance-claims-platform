{{ config(materialized='table') }}

with date_spine as (
    select distinct
        incident_date as full_date
    from {{ ref('stg_insurance_claims') }}
    where incident_date is not null
),

date_details as (
    select
        -- Surrogate key in YYYYMMDD format
        CAST(DATE_FORMAT(full_date, '%Y%m%d') AS UNSIGNED)  as date_id,
        full_date,

        -- Year / Month / Quarter
        YEAR(full_date)                                      as year,
        MONTH(full_date)                                     as month,
        MONTHNAME(full_date)                                 as month_name,
        QUARTER(full_date)                                   as quarter,

        -- Day info
        DAY(full_date)                                       as day_of_month,
        DAYNAME(full_date)                                   as day_of_week,

        -- Weekend flag
        CASE
            WHEN DAYNAME(full_date) IN ('Saturday', 'Sunday') THEN TRUE
            ELSE FALSE
        END                                                  as is_weekend,

        -- Season
        CASE
            WHEN MONTH(full_date) IN (12, 1, 2)  THEN 'Winter'
            WHEN MONTH(full_date) IN (3, 4, 5)   THEN 'Spring'
            WHEN MONTH(full_date) IN (6, 7, 8)   THEN 'Summer'
            WHEN MONTH(full_date) IN (9, 10, 11) THEN 'Fall'
        END                                                  as season

    from date_spine
)

select * from date_details