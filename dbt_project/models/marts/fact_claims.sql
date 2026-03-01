{{ config(materialized='table') }}

with stg as (
    select * from {{ ref('stg_insurance_claims') }}
),

dim_policy as (
    select * from {{ ref('dim_policy') }}
),

dim_insured as (
    select * from {{ ref('dim_insured') }}
),

dim_incident as (
    select * from {{ ref('dim_incident') }}
),

dim_vehicle as (
    select * from {{ ref('dim_vehicle') }}
),

dim_date as (
    select * from {{ ref('dim_date') }}
),

fact_claims as (
    select
        -- Surrogate key
        ROW_NUMBER() OVER (ORDER BY stg.policy_number, stg.incident_date) as claim_id,

        -- Foreign keys
        dp.policy_id,
        di.insured_id,
        dinc.incident_id,
        dv.vehicle_id,
        dd.date_id,

        -- Claim amounts
        stg.total_claim_amount,
        stg.injury_claim,
        stg.property_claim,
        stg.vehicle_claim,

        -- Incident details
        stg.property_damage,
        stg.bodily_injuries,
        stg.witnesses,
        stg.police_report_available,

        -- Derived metrics
        ROUND(stg.total_claim_amount / NULLIF(stg.policy_annual_premium, 0), 4)
                                                     as claim_to_premium_ratio,
        ROUND(stg.injury_claim / NULLIF(stg.total_claim_amount, 0) * 100, 2)
                                                     as injury_claim_pct,
        ROUND(stg.vehicle_claim / NULLIF(stg.total_claim_amount, 0) * 100, 2)
                                                     as vehicle_claim_pct,

        -- Target variable
        CASE
            WHEN stg.fraud_reported = 'Y' THEN 1
            ELSE 0
        END                                          as fraud_reported

    from stg
    left join dim_policy   dp   on stg.policy_number  = dp.policy_number
    left join dim_insured  di   on stg.insured_zip     = di.insured_zip
                                and stg.insured_occupation = di.insured_occupation
    left join dim_incident dinc on stg.incident_type   = dinc.incident_type
                                and stg.incident_city  = dinc.incident_city
    left join dim_vehicle  dv   on stg.auto_make       = dv.auto_make
                                and stg.auto_model     = dv.auto_model
                                and stg.auto_year      = dv.auto_year
    left join dim_date     dd   on stg.incident_date   = dd.full_date
)

select * from fact_claims