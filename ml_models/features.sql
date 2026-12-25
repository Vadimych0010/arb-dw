-- Ознаки адсета за перші 3 дні і факт за дні 4-6 (для навчання)
WITH days AS (
    SELECT s.adset_key, s.adset_name, s.campaign_id, s.launch_date, f.offer_key, f.geo_key,
           d.full_date - s.launch_date + 1 AS day_num,
           f.impressions, f.clicks, f.unique_visits, f.registrations, f.ftd_count + f.ftd_late AS ftd, f.spend
    FROM dw.fact_campaign_daily f
    JOIN dw.dim_adset s USING (adset_key)
    JOIN dw.dim_date d USING (date_key)
), rate AS (
    SELECT offer_key, geo_key, MAX(payout) AS cpa_rate   -- ставка офера за FTD
    FROM dw.fact_player_event
    WHERE event_type = 'ftd'
    GROUP BY offer_key, geo_key
)
SELECT adset_key, adset_name, campaign_id, launch_date, cpa_rate,
       SUM(spend)         FILTER (WHERE day_num <= 3) AS spend,
       SUM(impressions)   FILTER (WHERE day_num <= 3) AS impressions,
       SUM(clicks)        FILTER (WHERE day_num <= 3) AS clicks,
       SUM(unique_visits) FILTER (WHERE day_num <= 3) AS uv,
       SUM(registrations) FILTER (WHERE day_num <= 3) AS regs,
       SUM(ftd)           FILTER (WHERE day_num <= 3) AS ftd,
       SUM(spend)         FILTER (WHERE day_num = 1) AS spend_1,
       SUM(impressions)   FILTER (WHERE day_num = 1) AS impressions_1,
       SUM(clicks)        FILTER (WHERE day_num = 1) AS clicks_1,
       SUM(unique_visits) FILTER (WHERE day_num = 1) AS uv_1,
       SUM(spend)         FILTER (WHERE day_num = 3) AS spend_3,
       SUM(impressions)   FILTER (WHERE day_num = 3) AS impressions_3,
       SUM(clicks)        FILTER (WHERE day_num = 3) AS clicks_3,
       SUM(unique_visits) FILTER (WHERE day_num = 3) AS uv_3,
       SUM(spend)         FILTER (WHERE day_num BETWEEN 4 AND 6) AS spend_next,
       SUM(ftd)           FILTER (WHERE day_num BETWEEN 4 AND 6) AS ftd_next
FROM days
JOIN rate USING (offer_key, geo_key)
GROUP BY adset_key, adset_name, campaign_id, launch_date, cpa_rate
HAVING MAX(day_num) >= %(min_days)s
ORDER BY launch_date, adset_key;
