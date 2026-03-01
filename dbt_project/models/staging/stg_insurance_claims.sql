{{ config(materialized='view') }}

with source as (
    select * from {{ source('insurance_raw', 'raw_insurance_claims') }}
),

cleaned as (
    select
        -- Policy Info
        policy_number,
        STR_TO_DATE(policy_bind_date, '%Y-%m-%d')   as policy_bind_date,
        policy_state,
        policy_csl,
        policy_deductable,
        policy_annual_premium,
        umbrella_limit,
        months_as_customer,
        age,

        -- Insured Person Info
        insured_zip,
        insured_sex,
        insured_education_level,
        insured_occupation,
        insured_hobbies,
        insured_relationship,
        `capital-gains`                              as capital_gains,
        `capital-loss`                               as capital_loss,

        -- Incident Info
        STR_TO_DATE(incident_date, '%Y-%m-%d')       as incident_date,
        incident_type,
        NULLIF(collision_type, '?')                  as collision_type,
        incident_severity,
        authorities_contacted,
        incident_state,
        incident_city,
        incident_location,
        incident_hour_of_the_day,
        number_of_vehicles_involved,
        NULLIF(property_damage, '?')                 as property_damage,
        bodily_injuries,
        witnesses,
        NULLIF(police_report_available, '?')         as police_report_available,

        -- Vehicle Info
        auto_make,
        auto_model,
        auto_year,

        -- Claim Amounts
        total_claim_amount,
        injury_claim,
        property_claim,
        vehicle_claim,

        -- Target
        fraud_reported

    from source
)

select * from cleaned