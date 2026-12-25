-- Adapted from Project 1: Gemini Data Science Agent
-- Original author: Abirami Sukumaran
-- Copyright 2026 Abirami Sukumaran
-- SPDX-License-Identifier: Apache-2.0
-- Modified for project-specific dataset configuration
-- and additional explanatory comments.
-- Project: AuraRetail Data Engineering Pipeline
-- Purpose: Create a Customer-360 analytical view.
-- Grain: One row per customer.
-- Approach: Aggregate transactional tables before joining
-- to prevent row multiplication.

CREATE OR REPLACE VIEW
`skill-ville-auraretail.auraretail_ds.v_customer_churn_features`
AS

-- Stage 1: Aggregate purchase behaviour per customer
WITH order_agg AS (
    SELECT
        customer_id,

        COUNT(DISTINCT order_id) AS total_orders,

        COUNTIF(rev_adj_flg = 'Y') AS adjusted_orders,

        -- Calculate the proportion of adjusted orders
        SAFE_DIVIDE(
            COUNTIF(rev_adj_flg = 'Y'),
            COUNT(DISTINCT order_id)
        ) AS return_rate,

        -- Exclude adjusted orders and negative amounts
        -- from clean lifetime revenue
        ROUND(SUM(
            CASE
                WHEN rev_adj_flg = 'N'
                     AND net_amount_usd > 0
                THEN net_amount_usd
                ELSE 0
            END
        ), 2) AS net_lifetime_spend_usd,

        -- Apply the original lab's average order value rule
        ROUND(AVG(
            CASE
                WHEN net_amount_usd > 0
                     AND net_amount_usd < 5000
                THEN net_amount_usd
            END
        ), 2) AS avg_order_value_usd,

        -- Calculate recency relative to the lab snapshot date
        DATE_DIFF(
            DATE '2026-10-31',
            MAX(order_date),
            DAY
        ) AS recency_days,

        COUNT(DISTINCT product_category)
            AS distinct_categories

    FROM `skill-ville-auraretail.auraretail_ds.orders`
    GROUP BY customer_id
),

-- Stage 2: Aggregate customer support interactions
ticket_agg AS (
    SELECT
        customer_id,
        COUNT(DISTINCT ticket_id) AS total_tickets,
        SUM(is_escalated) AS escalated_tickets,
        ROUND(AVG(resolution_hours), 2)
            AS avg_resolution_hours,
        ROUND(AVG(csat_score), 2) AS avg_csat_score
    FROM `skill-ville-auraretail.auraretail_ds.support_tickets`
    GROUP BY customer_id
),

-- Stage 3: Aggregate website engagement
event_agg AS (
    SELECT
        customer_id,
        COUNT(DISTINCT event_id) AS web_events_90d,
        COUNTIF(event_type = 'add_to_cart')
            AS add_to_cart_90d,
        COUNTIF(event_type = 'checkout_start')
            AS checkout_starts_90d,
        ROUND(AVG(session_duration_sec), 1)
            AS avg_session_sec_90d
    FROM `skill-ville-auraretail.auraretail_ds.web_events`
    GROUP BY customer_id
)

-- Stage 4: Combine all customer-level features
SELECT
    c.customer_id,
    c.region,

    -- Handle missing demographic information
    COALESCE(NULLIF(c.age_band, ''), 'Unknown')
        AS age_band,

    -- Treat legacy category codes as categorical values
    CAST(c.cust_tier_cd AS STRING) AS cust_tier_cd,
    c.primary_channel,
    CAST(c.chnl_src_id AS STRING) AS chnl_src_id,

    c.tenure_days,
    c.email_opt_in,

    -- NONE represents a missing recorded campaign ID
    COALESCE(NULLIF(c.last_campaign_id, ''), 'NONE')
        AS last_campaign_id,

    -- Replace missing purchase aggregates
    COALESCE(o.total_orders, 0) AS total_orders,
    COALESCE(o.adjusted_orders, 0) AS adjusted_orders,
    ROUND(COALESCE(o.return_rate, 0.0), 4) AS return_rate,
    COALESCE(o.net_lifetime_spend_usd, 0.0)
        AS net_lifetime_spend_usd,
    COALESCE(o.avg_order_value_usd, 0.0)
        AS avg_order_value_usd,
    COALESCE(o.recency_days, 365) AS recency_days,
    COALESCE(o.distinct_categories, 0)
        AS distinct_categories,

    -- Replace missing support aggregates
    COALESCE(t.total_tickets, 0) AS total_tickets,
    COALESCE(t.escalated_tickets, 0)
        AS escalated_tickets,
    COALESCE(t.avg_resolution_hours, 0.0)
        AS avg_resolution_hours,

    -- Use the original lab's default CSAT value
    COALESCE(t.avg_csat_score, 3.5) AS avg_csat_score,

    -- Replace missing web engagement aggregates
    COALESCE(e.web_events_90d, 0) AS web_events_90d,
    COALESCE(e.add_to_cart_90d, 0) AS add_to_cart_90d,
    COALESCE(e.checkout_starts_90d, 0)
        AS checkout_starts_90d,
    COALESCE(e.avg_session_sec_90d, 0.0)
        AS avg_session_sec_90d,

    -- Retain the target variable for later ML analysis
    c.churned

-- LEFT JOIN preserves customers without matching activity
FROM `skill-ville-auraretail.auraretail_ds.customers` c
LEFT JOIN order_agg o USING (customer_id)
LEFT JOIN ticket_agg t USING (customer_id)
LEFT JOIN event_agg e USING (customer_id);