-- Q2. Звіт по чеках: сума депозитів гравців у % від спенду, 10 кампаній з найнижчим чеком (від 10 FTD)
WITH sp AS (
    SELECT s.campaign_id, SUM(f.spend) AS spend
    FROM dw.fact_campaign_daily f
    JOIN dw.dim_adset s USING (adset_key)
    GROUP BY s.campaign_id
), dep AS (
    SELECT s.campaign_id,
           COUNT(DISTINCT e.player_key) FILTER (WHERE e.event_type = 'ftd') AS ftd_players,
           COUNT(DISTINCT e.player_key) FILTER (WHERE e.event_type = 'redeposit') AS redep_players,
           SUM(e.deposit_amount) AS deposits_sum
    FROM dw.fact_player_event e
    JOIN dw.dim_adset s USING (adset_key)
    GROUP BY s.campaign_id
)
SELECT campaign_id, sp.spend, dep.deposits_sum,
       ROUND(100 * dep.deposits_sum / NULLIF(sp.spend, 0), 1) AS check_pct,
       dep.ftd_players,
       ROUND(100.0 * dep.redep_players / NULLIF(dep.ftd_players, 0), 1) AS redeposit_share_pct
FROM sp
JOIN dep USING (campaign_id)
WHERE dep.ftd_players >= 10
ORDER BY check_pct
LIMIT 10;
