WITH validation AS (

    SELECT 'customers' AS table_name,
           5000 AS expected_rows,
           COUNT(*) AS actual_rows
    FROM `skill-ville-auraretail.auraretail_ds.customers`

    UNION ALL

    SELECT 'orders', 29300, COUNT(*)
    FROM `skill-ville-auraretail.auraretail_ds.orders`

    UNION ALL

    SELECT 'support_tickets', 2493, COUNT(*)
    FROM `skill-ville-auraretail.auraretail_ds.support_tickets`

    UNION ALL

    SELECT 'web_events', 43614, COUNT(*)
    FROM `skill-ville-auraretail.auraretail_ds.web_events`

    UNION ALL

    SELECT 'marketing_campaigns', 6, COUNT(*)
    FROM `skill-ville-auraretail.auraretail_ds.marketing_campaigns`
)

SELECT
    table_name,
    expected_rows,
    actual_rows,
    actual_rows - expected_rows AS difference,
    CASE
        WHEN actual_rows = expected_rows THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status
FROM validation;