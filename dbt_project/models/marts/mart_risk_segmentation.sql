{{ config(materialized='table') }}

with fact as (
    select * from {{ ref('fact_claims') }}
),

insured as (
    select * from {{ ref('dim_insured') }}
),

policy as (
    select * from {{ ref('dim_policy') }}
),

aggregated as (
    select
        ins.insured_zip,
        ins.insured_occupation,
        ins.insured_education_level,
        ins.insured_hobbies,
        p.policy_state,
        p.policy_deductable,

        -- Aggregations
        COUNT(*)                                         as total_claims,
        ROUND(AVG(fact.total_claim_amount), 2)           as avg_claim_amount,
        SUM(fact.total_claim_amount)                     as total_claim_amount,
        ROUND(SUM(fact.fraud_reported) / COUNT(*) * 100, 2)
                                                         as fraud_rate_pct,
        ROUND(AVG(fact.claim_to_premium_ratio), 4)       as avg_claim_to_premium_ratio,
        SUM(fact.bodily_injuries)                        as total_bodily_injuries,
        SUM(fact.witnesses)                              as total_witnesses

    from fact
    left join insured ins on fact.insured_id = ins.insured_id
    left join policy  p   on fact.policy_id  = p.policy_id

    group by
        ins.insured_zip,
        ins.insured_occupation,
        ins.insured_education_level,
        ins.insured_hobbies,
        p.policy_state,
        p.policy_deductable
),

risk_scored as (
    select
        *,
        -- Risk score 0-100
        ROUND(
            (fraud_rate_pct * 0.4) +
            (LEAST(avg_claim_to_premium_ratio * 10, 40)) +
            (LEAST(total_claims * 2, 20)),
        2)                                               as risk_score,

        -- Risk tier
        CASE
            WHEN (fraud_rate_pct * 0.4) +
                 (LEAST(avg_claim_to_premium_ratio * 10, 40)) +
                 (LEAST(total_claims * 2, 20)) >= 60 THEN 'High'
            WHEN (fraud_rate_pct * 0.4) +
                 (LEAST(avg_claim_to_premium_ratio * 10, 40)) +
                 (LEAST(total_claims * 2, 20)) >= 30 THEN 'Medium'
            ELSE 'Low'
        END                                              as risk_tier

    from aggregated
)

select * from risk_scored