-- Project: AuraRetail Data Engineering Pipeline
-- Purpose: Reconcile revenue and order counts between
-- the raw orders table and both analytical views.

-- Stage 1: Calculate the baseline from raw order records
WITH source_metrics AS (
    SELECT
        ROUND(SUM(
            CASE
                WHEN rev_adj_flg = 'N'
                     AND net_amount_usd > 0
                THEN CAST(net_amount_usd AS NUMERIC)
                ELSE 0
            END
        ), 2) AS total_revenue,

        COUNT(DISTINCT order_id) AS total_orders

    FROM `skill-ville-auraretail.auraretail_ds.orders`
),

-- Stage 2: Calculate metrics from the Customer-360 view
customer_metrics AS (
    SELECT
        ROUND(SUM(
            CAST(net_lifetime_spend_usd AS NUMERIC)
        ), 2) AS total_revenue,

        SUM(total_orders) AS total_orders

    FROM
    `skill-ville-auraretail.auraretail_ds.v_customer_churn_features`
),

-- Stage 3: Calculate metrics from the daily revenue view
regional_metrics AS (
    SELECT
        ROUND(SUM(
            CAST(daily_net_revenue AS NUMERIC)
        ), 2) AS total_revenue,

        SUM(order_count) AS total_orders

    FROM
    `skill-ville-auraretail.auraretail_ds.v_daily_region_revenue`
),

-- Stage 4: Combine the reconciliation checks
validation AS (
    SELECT
        'Customer-360 revenue' AS validation_check,
        s.total_revenue AS source_value,
        c.total_revenue AS view_value
    FROM source_metrics s
    CROSS JOIN customer_metrics c

    UNION ALL

    SELECT
        'Daily regional revenue',
        s.total_revenue,
        r.total_revenue
    FROM source_metrics s
    CROSS JOIN regional_metrics r

    UNION ALL

    SELECT
        'Customer-360 order count',
        s.total_orders,
        c.total_orders
    FROM source_metrics s
    CROSS JOIN customer_metrics c

    UNION ALL

    SELECT
        'Daily regional order count',
        s.total_orders,
        r.total_orders
    FROM source_metrics s
    CROSS JOIN regional_metrics r
)

-- Stage 5: Automatically classify each validation result
SELECT
    validation_check,
    source_value,
    view_value,
    ROUND(view_value - source_value, 2) AS difference,

    CASE
        WHEN view_value = source_value THEN 'PASS'
        ELSE 'FAIL'
    END AS validation_status

FROM validation;