-- Project: AuraRetail Data Engineering Pipeline
-- Purpose: Export daily regional revenue metrics
-- for business analysis and potential forecasting.

SELECT *
FROM
`skill-ville-auraretail.auraretail_ds.v_daily_region_revenue`

-- Arrange the data chronologically by region
ORDER BY order_date, region;