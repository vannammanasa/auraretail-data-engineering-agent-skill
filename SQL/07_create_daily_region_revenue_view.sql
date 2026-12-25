-- Adapted from Project 1: Gemini Data Science Agent
-- Original author: Abirami Sukumaran
-- Copyright 2026 Abirami Sukumaran
-- SPDX-License-Identifier: Apache-2.0
-- Modified for project-specific dataset configuration
-- and additional explanatory comments.
-- Project: AuraRetail Data Engineering Pipeline
-- Purpose: Create a daily regional revenue analytical view.
-- Grain: One row per order date and region.
-- Revenue rule: Exclude adjusted orders and negative amounts.

CREATE OR REPLACE VIEW
`skill-ville-auraretail.auraretail_ds.v_daily_region_revenue`
AS

SELECT
    -- Date and region dimensions
    order_date,
    region,

    -- Calculate clean daily net revenue
    ROUND(
        SUM(
            CASE
                WHEN rev_adj_flg = 'N'
                     AND net_amount_usd > 0
                THEN net_amount_usd
                ELSE 0
            END
        ),
        2
    ) AS daily_net_revenue,

    -- Count all distinct orders, including adjusted orders
    COUNT(DISTINCT order_id) AS order_count

FROM `skill-ville-auraretail.auraretail_ds.orders`

-- Aggregate revenue at the daily regional level
GROUP BY order_date, region;