{{ config(materialized='table') }}

with source as (
    select * from {{ ref('stg_insurance_claims') }}
),

dim_policy as (
    select
        -- Surrogate key (new row for each version)
        ROW_NUMBER() OVER (ORDER BY policy_number, policy_bind_date) as policy_id,

        -- Natural key (stays same across versions)
        policy_number,

        -- Policy attributes
        policy_state,
        policy_csl,
        policy_deductable,
        policy_annual_premium,
        umbrella_limit,
        months_as_customer,
        age,
        policy_bind_date,

        -- SCD Type 2 columns
        policy_bind_date                             as valid_from,
        CAST('9999-12-31' AS DATE)                   as valid_to,
        TRUE                                         as is_current

    from source
)

select * from dim_policy