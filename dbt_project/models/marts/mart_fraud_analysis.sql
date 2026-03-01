{{ config(materialized='table') }}

with fact as (
    select * from {{ ref('fact_claims') }}
),

incidents as (
    select * from {{ ref('dim_incident') }}
),

insured as (
    select * from {{ ref('dim_insured') }}
),

mart_fraud_analysis as (
    select
        i.incident_type,
        i.incident_severity,
        i.authorities_contacted,
        i.time_of_day,
        ins.insured_occupation,
        ins.insured_hobbies,
        ins.insured_education_level,
        fact.police_report_available,
        fact.property_damage,

        -- Aggregations
        COUNT(*)                                         as total_claims,
        SUM(fact.fraud_reported)                         as fraud_count,
        ROUND(SUM(fact.fraud_reported) / COUNT(*) * 100, 2)
                                                         as fraud_rate_pct,
        ROUND(AVG(fact.total_claim_amount), 2)           as avg_claim_amount,
        ROUND(AVG(fact.claim_to_premium_ratio), 4)       as avg_claim_to_premium_ratio,
        SUM(fact.total_claim_amount)                     as total_claim_amount

    from fact
    left join incidents  i   on fact.incident_id  = i.incident_id
    left join insured    ins on fact.insured_id    = ins.insured_id

    group by
        i.incident_type,
        i.incident_severity,
        i.authorities_contacted,
        i.time_of_day,
        ins.insured_occupation,
        ins.insured_hobbies,
        ins.insured_education_level,
        fact.police_report_available,
        fact.property_damage
)

select * from mart_fraud_analysis