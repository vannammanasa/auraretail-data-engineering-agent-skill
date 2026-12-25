WITH fk_validation AS (

    SELECT 'orders -> customers' AS relationship,
           COUNT(*) AS invalid_records
    FROM `skill-ville-auraretail.auraretail_ds.orders` o
    WHERE NOT EXISTS (
        SELECT 1
        FROM `skill-ville-auraretail.auraretail_ds.customers` c
        WHERE c.customer_id = o.customer_id
    )

    UNION ALL

    SELECT 'support_tickets -> customers', COUNT(*)
    FROM `skill-ville-auraretail.auraretail_ds.support_tickets` s
    WHERE NOT EXISTS (
        SELECT 1
        FROM `skill-ville-auraretail.auraretail_ds.customers` c
        WHERE c.customer_id = s.customer_id
    )

    UNION ALL

    SELECT 'web_events -> customers', COUNT(*)
    FROM `skill-ville-auraretail.auraretail_ds.web_events` w
    WHERE NOT EXISTS (
        SELECT 1
        FROM `skill-ville-auraretail.auraretail_ds.customers` c
        WHERE c.customer_id = w.customer_id
    )

    UNION ALL

    SELECT 'customers -> marketing_campaigns', COUNT(*)
    FROM `skill-ville-auraretail.auraretail_ds.customers` c
    WHERE NULLIF(TRIM(c.last_campaign_id), '') IS NOT NULL
      AND NOT EXISTS (
        SELECT 1
        FROM `skill-ville-auraretail.auraretail_ds.marketing_campaigns` m
        WHERE m.campaign_id = c.last_campaign_id
    )
)

SELECT *,
    CASE
        WHEN invalid_records = 0 THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status
FROM fk_validation;