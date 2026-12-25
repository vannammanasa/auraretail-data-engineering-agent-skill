-- Project: AuraRetail Data Engineering Pipeline
-- Purpose: Validate the Customer-360 analytical view.
-- Expected grain: One row per customer.

WITH view_validation AS (
    SELECT
        -- Count all records in the analytical view
        COUNT(*) AS total_rows,

        -- Count distinct, non-empty customer identifiers
        COUNT(DISTINCT NULLIF(TRIM(customer_id), ''))
            AS unique_customers,

        -- Check for missing customer identifiers
        COUNTIF(NULLIF(TRIM(customer_id), '') IS NULL)
            AS missing_customer_ids,

        -- Identify repeated customer identifiers
        COUNT(NULLIF(TRIM(customer_id), ''))
            - COUNT(DISTINCT NULLIF(TRIM(customer_id), ''))
            AS duplicate_customers

    FROM
    `skill-ville-auraretail.auraretail_ds.v_customer_churn_features`
),

-- Inspect the metadata to verify the view's column count
schema_validation AS (
    SELECT COUNT(*) AS total_columns
    FROM
    `skill-ville-auraretail.auraretail_ds.INFORMATION_SCHEMA.COLUMNS`
    WHERE table_name = 'v_customer_churn_features'
)

-- Generate the final validation status
SELECT
    v.*,
    s.total_columns,

    CASE
        WHEN v.total_rows = 5000
             AND v.unique_customers = 5000
             AND v.missing_customer_ids = 0
             AND v.duplicate_customers = 0
             AND s.total_columns = 25
        THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status

FROM view_validation v
CROSS JOIN schema_validation s;