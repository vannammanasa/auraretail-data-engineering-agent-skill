-- Project: AuraRetail Data Engineering Pipeline
-- Step 9: Churn Label Validation
-- Purpose: Ensure that the target column contains
-- only valid binary values (0 or 1).

SELECT
    COUNT(*) AS total_customers,

    -- Count customers with valid churn labels
    COUNTIF(churned IN (0, 1)) AS valid_churn_labels,

    -- Identify missing or invalid churn labels
    COUNTIF(
        churned IS NULL OR churned NOT IN (0, 1)
    ) AS invalid_churn_labels

FROM `skill-ville-auraretail.auraretail_ds.customers`;