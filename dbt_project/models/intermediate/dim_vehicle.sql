{{ config(materialized='table') }}

with source as (
    select * from {{ ref('stg_insurance_claims') }}
),

dim_vehicle as (
    select
        -- Surrogate key
        ROW_NUMBER() OVER (ORDER BY auto_make, auto_model, auto_year) as vehicle_id,

        -- Vehicle attributes
        auto_make,
        auto_model,
        auto_year,

        -- Derived columns
        (2015 - auto_year)                           as vehicle_age,

        CASE
            WHEN (2015 - auto_year) <= 3  THEN 'New'
            WHEN (2015 - auto_year) <= 10 THEN 'Mid'
            ELSE 'Old'
        END                                          as vehicle_age_group

    from source
)

select * from dim_vehicle