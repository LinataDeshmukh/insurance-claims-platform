{{ config(materialized='table') }}

with source as (
    select * from {{ ref('stg_insurance_claims') }}
),

dim_incident as (
    select
        -- Surrogate key
        ROW_NUMBER() OVER (ORDER BY incident_type, incident_city) as incident_id,

        -- Incident attributes
        incident_type,
        collision_type,
        incident_severity,
        authorities_contacted,
        incident_state,
        incident_city,
        incident_location,
        incident_hour_of_the_day,
        number_of_vehicles_involved,

        -- Derived: time of day
        CASE
            WHEN incident_hour_of_the_day BETWEEN 0  AND 5  THEN 'Night'
            WHEN incident_hour_of_the_day BETWEEN 6  AND 11 THEN 'Morning'
            WHEN incident_hour_of_the_day BETWEEN 12 AND 17 THEN 'Afternoon'
            WHEN incident_hour_of_the_day BETWEEN 18 AND 23 THEN 'Evening'
        END                                                   as time_of_day

    from source
)

select * from dim_incident