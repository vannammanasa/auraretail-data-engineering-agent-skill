-- Project: AuraRetail Data Engineering Pipeline
-- Purpose: Export customer-level analytical features
-- for offline analysis and machine learning.

SELECT *
FROM
`skill-ville-auraretail.auraretail_ds.v_customer_churn_features`

-- Ensure consistent ordering of customer records
ORDER BY customer_id;