SELECT
    'customers' AS table_name,
    'Missing age band' AS quality_check,
    COUNTIF(NULLIF(TRIM(age_band), '') IS NULL) AS affected_rows
FROM `skill-ville-auraretail.auraretail_ds.customers`

UNION ALL

SELECT
    'customers',
    'Missing campaign ID',
    COUNTIF(NULLIF(TRIM(last_campaign_id), '') IS NULL)
FROM `skill-ville-auraretail.auraretail_ds.customers`

UNION ALL

SELECT
    'orders',
    'Negative gross amount',
    COUNTIF(gross_amount_usd < 0)
FROM `skill-ville-auraretail.auraretail_ds.orders`

UNION ALL

SELECT
    'orders',
    'Negative net amount',
    COUNTIF(net_amount_usd < 0)
FROM `skill-ville-auraretail.auraretail_ds.orders`

UNION ALL

SELECT
    'support_tickets',
    'Missing CSAT score',
    COUNTIF(csat_score IS NULL)
FROM `skill-ville-auraretail.auraretail_ds.support_tickets`

UNION ALL

SELECT
    'customers',
    'Invalid churn label',
    COUNTIF(churned IS NULL OR churned NOT IN (0, 1))
FROM `skill-ville-auraretail.auraretail_ds.customers`;