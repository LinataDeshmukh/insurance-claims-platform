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

mart_incident_hotspots as (
    select
        -- Location
        i.incident_state,
        i.incident_city,

        -- Incident attributes
        i.incident_type,
        i.incident_severity,
        i.time_of_day,
        i.number_of_vehicles_involved,

        -- Time attributes
        d.is_weekend,
        d.season,
        d.year,
        d.month_name,

        -- Aggregations
        COUNT(*)                                         as total_incidents,
        SUM(fact.total_claim_amount)                     as total_claim_amount,
        ROUND(AVG(fact.total_claim_amount), 2)           as avg_claim_amount,
        SUM(fact.fraud_reported)                         as fraud_count,
        ROUND(SUM(fact.fraud_reported) / COUNT(*) * 100, 2)
                                                         as fraud_rate_pct,
        SUM(fact.bodily_injuries)                        as total_bodily_injuries,
        SUM(fact.witnesses)                              as total_witnesses,

        -- Derived severity score
        ROUND(AVG(
            CASE incident_severity
                WHEN 'Trivial Damage' THEN 1
                WHEN 'Minor Damage'   THEN 2
                WHEN 'Major Damage'   THEN 3
                WHEN 'Total Loss'     THEN 4
                ELSE 0
            END
        ), 2)                                            as avg_severity_score

    from fact
    left join incidents i on fact.incident_id = i.incident_id
    left join dates     d on fact.date_id     = d.date_id

    group by
        i.incident_state,
        i.incident_city,
        i.incident_type,
        i.incident_severity,
        i.time_of_day,
        i.number_of_vehicles_involved,
        d.is_weekend,
        d.season,
        d.year,
        d.month_name
)

select * from mart_incident_hotspots