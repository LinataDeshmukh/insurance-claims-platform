{{ config(materialized='table') }}

with raw as (
    select * from {{ source('insurance_raw', 'raw_insurance_claims') }}
),

quality_checks as (

    -- policy_number
    select
        'raw_insurance_claims'          as table_name,
        'policy_number'                 as column_name,
        COUNT(*)                        as total_rows,
        SUM(CASE WHEN policy_number IS NULL THEN 1 ELSE 0 END)
                                        as null_count,
        ROUND(SUM(CASE WHEN policy_number IS NULL THEN 1 ELSE 0 END) / COUNT(*) * 100, 2)
                                        as null_pct,
        COUNT(DISTINCT policy_number)   as distinct_count,
        COUNT(*) - COUNT(DISTINCT policy_number)
                                        as duplicate_count,
        SUM(CASE WHEN policy_number IS NULL THEN 1 ELSE 0 END)
                                        as invalid_value_count
    from raw

    union all

    -- fraud_reported
    select
        'raw_insurance_claims',
        'fraud_reported',
        COUNT(*),
        SUM(CASE WHEN fraud_reported IS NULL THEN 1 ELSE 0 END),
        ROUND(SUM(CASE WHEN fraud_reported IS NULL THEN 1 ELSE 0 END) / COUNT(*) * 100, 2),
        COUNT(DISTINCT fraud_reported),
        0,
        SUM(CASE WHEN fraud_reported NOT IN ('Y', 'N') THEN 1 ELSE 0 END)
    from raw

    union all

    -- collision_type
    select
        'raw_insurance_claims',
        'collision_type',
        COUNT(*),
        SUM(CASE WHEN collision_type IS NULL OR collision_type = '?' THEN 1 ELSE 0 END),
        ROUND(SUM(CASE WHEN collision_type IS NULL OR collision_type = '?' THEN 1 ELSE 0 END) / COUNT(*) * 100, 2),
        COUNT(DISTINCT collision_type),
        0,
        SUM(CASE WHEN collision_type = '?' THEN 1 ELSE 0 END)
    from raw

    union all

    -- property_damage
    select
        'raw_insurance_claims',
        'property_damage',
        COUNT(*),
        SUM(CASE WHEN property_damage IS NULL OR property_damage = '?' THEN 1 ELSE 0 END),
        ROUND(SUM(CASE WHEN property_damage IS NULL OR property_damage = '?' THEN 1 ELSE 0 END) / COUNT(*) * 100, 2),
        COUNT(DISTINCT property_damage),
        0,
        SUM(CASE WHEN property_damage = '?' THEN 1 ELSE 0 END)
    from raw

    union all

    -- police_report_available
    select
        'raw_insurance_claims',
        'police_report_available',
        COUNT(*),
        SUM(CASE WHEN police_report_available IS NULL OR police_report_available = '?' THEN 1 ELSE 0 END),
        ROUND(SUM(CASE WHEN police_report_available IS NULL OR police_report_available = '?' THEN 1 ELSE 0 END) / COUNT(*) * 100, 2),
        COUNT(DISTINCT police_report_available),
        0,
        SUM(CASE WHEN police_report_available = '?' THEN 1 ELSE 0 END)
    from raw

    union all

    -- total_claim_amount
    select
        'raw_insurance_claims',
        'total_claim_amount',
        COUNT(*),
        SUM(CASE WHEN total_claim_amount IS NULL THEN 1 ELSE 0 END),
        ROUND(SUM(CASE WHEN total_claim_amount IS NULL THEN 1 ELSE 0 END) / COUNT(*) * 100, 2),
        COUNT(DISTINCT total_claim_amount),
        0,
        SUM(CASE WHEN total_claim_amount <= 0 THEN 1 ELSE 0 END)
    from raw
)

select
    table_name,
    column_name,
    total_rows,
    null_count,
    null_pct,
    distinct_count,
    duplicate_count,
    invalid_value_count,
    NOW()                               as checked_at
from quality_checks