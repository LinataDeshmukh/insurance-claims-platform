{{ config(materialized='table') }}

with source as (
    select * from {{ ref('stg_insurance_claims') }}
),

dim_insured as (
    select
        -- Surrogate key
        ROW_NUMBER() OVER (ORDER BY insured_zip, insured_occupation) as insured_id,

        -- Insured attributes
        insured_zip,
        insured_sex,
        insured_education_level,
        insured_occupation,
        insured_hobbies,
        insured_relationship,

        -- Financial profile
        capital_gains,
        capital_loss,

        -- Derived column
        (capital_gains - capital_loss)               as net_capital

    from source
)

select * from dim_insured