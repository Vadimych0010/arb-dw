-- Q2. Звіт по чеках: сума депозитів гравців у % від спенду, по кампаніях
WITH sp AS (
    SELECT campaign_key, SUM(spend) AS spend
    FROM dw.fact_campaign_daily
    GROUP BY campaign_key
), dep AS (
    SELECT campaign_key,
           COUNT(DISTINCT player_key) FILTER (WHERE event_type = 'ftd') AS ftd_players,
           COUNT(DISTINCT player_key) FILTER (WHERE event_type = 'redeposit') AS redep_players,
           SUM(deposit_amount) AS deposits_sum
    FROM dw.fact_player_event
    GROUP BY campaign_key
)
SELECT c.campaign_id, sp.spend, dep.deposits_sum,
       ROUND(100 * dep.deposits_sum / NULLIF(sp.spend, 0), 1) AS check_pct,
       dep.ftd_players,
       ROUND(100.0 * dep.redep_players / NULLIF(dep.ftd_players, 0), 1) AS redeposit_share_pct
FROM sp
JOIN dep USING (campaign_key)
JOIN dw.dim_campaign c USING (campaign_key)
ORDER BY check_pct;
