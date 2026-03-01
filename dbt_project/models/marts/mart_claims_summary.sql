{{ config(materialized='table') }}

with fact as (
    select * from {{ ref('fact_claims') }}
),

incidents as (
    select * from {{ ref('dim_incident') }}
),

dates as (
    select * from {{ ref('dim_date') }}
),

mart_claims_summary as (
    select
        -- Time dimensions
        d.year,
        d.month,
        d.month_name,
        d.quarter,
        d.season,

        -- Location dimensions
        i.incident_state,
        i.incident_city,

        -- Incident dimensions
        i.incident_type,
        i.incident_severity,
        i.authorities_contacted,

        -- Aggregations
        COUNT(*)                                     as total_claims,
        SUM(fact.total_claim_amount)                 as total_claim_amount,
        ROUND(AVG(fact.total_claim_amount), 2)       as avg_claim_amount,
        MAX(fact.total_claim_amount)                 as max_claim_amount,
        MIN(fact.total_claim_amount)                 as min_claim_amount,
        SUM(fact.fraud_reported)                     as total_fraud_claims,
        ROUND(SUM(fact.fraud_reported) / COUNT(*) * 100, 2)
                                                     as fraud_rate_pct,
        SUM(fact.injury_claim)                       as total_injury_claims,
        SUM(fact.property_claim)                     as total_property_claims,
        SUM(fact.vehicle_claim)                      as total_vehicle_claims

    from fact
    left join incidents i on fact.incident_id = i.incident_id
    left join dates     d on fact.date_id     = d.date_id

    group by
        d.year,
        d.month,
        d.month_name,
        d.quarter,
        d.season,
        i.incident_state,
        i.incident_city,
        i.incident_type,
        i.incident_severity,
        i.authorities_contacted
)

select * from mart_claims_summary