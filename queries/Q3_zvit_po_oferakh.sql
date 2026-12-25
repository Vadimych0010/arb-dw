-- Q3. Звіт по оферах: стата, зведена до офера і гео (обидва факти)
WITH st AS (
    SELECT offer_key, geo_key, SUM(spend) AS spend, SUM(revenue) AS revenue, SUM(ftd_count + ftd_late) AS ftd
    FROM dw.fact_campaign_daily
    GROUP BY offer_key, geo_key
), ch AS (
    SELECT offer_key, geo_key, SUM(deposit_amount) AS deposits_sum
    FROM dw.fact_player_event
    GROUP BY offer_key, geo_key
)
SELECT o.offer_name, g.country_code AS geo, st.spend, st.revenue, st.ftd,
       ROUND(100 * (st.revenue - st.spend) / NULLIF(st.spend, 0), 1) AS roi_pct,
       ROUND(st.spend / NULLIF(st.ftd, 0), 2) AS ftd_cost,
       ROUND(100 * ch.deposits_sum / NULLIF(st.spend, 0), 1) AS check_pct
FROM st
JOIN ch USING (offer_key, geo_key)
JOIN dw.dim_offer o USING (offer_key)
JOIN dw.dim_geo g USING (geo_key)
ORDER BY roi_pct DESC;
