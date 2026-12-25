WITH primary_ids AS (

    SELECT 'customers' AS table_name,
           customer_id AS record_id
    FROM `skill-ville-auraretail.auraretail_ds.customers`

    UNION ALL

    SELECT 'orders', order_id
    FROM `skill-ville-auraretail.auraretail_ds.orders`

    UNION ALL

    SELECT 'support_tickets', ticket_id
    FROM `skill-ville-auraretail.auraretail_ds.support_tickets`

    UNION ALL

    SELECT 'web_events', event_id
    FROM `skill-ville-auraretail.auraretail_ds.web_events`

    UNION ALL

    SELECT 'marketing_campaigns', campaign_id
    FROM `skill-ville-auraretail.auraretail_ds.marketing_campaigns`
)

SELECT
    table_name,
    COUNT(*) AS total_rows,
    COUNT(DISTINCT NULLIF(TRIM(record_id), '')) AS unique_ids,
    COUNTIF(NULLIF(TRIM(record_id), '') IS NULL) AS missing_ids,
    COUNT(NULLIF(TRIM(record_id), ''))
        - COUNT(DISTINCT NULLIF(TRIM(record_id), '')) AS duplicate_ids,
    CASE
        WHEN COUNT(*) = COUNT(DISTINCT NULLIF(TRIM(record_id), ''))
        THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status
FROM primary_ids
GROUP BY table_name
ORDER BY table_name;