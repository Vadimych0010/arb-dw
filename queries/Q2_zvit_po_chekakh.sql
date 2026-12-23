-- Q2. Звіт по чеках: депозити гравців по кампаніях
SELECT c.campaign_id,
       COUNT(DISTINCT e.player_key) FILTER (WHERE e.event_type = 'ftd') AS ftd_players,
       COUNT(*) FILTER (WHERE e.event_type IN ('ftd', 'redeposit')) AS deposits,
       SUM(e.deposit_amount) AS deposits_sum,
       ROUND(AVG(e.deposit_amount) FILTER (WHERE e.event_type IN ('ftd', 'redeposit')), 2) AS avg_check,
       ROUND(100.0 * COUNT(DISTINCT e.player_key) FILTER (WHERE e.event_type = 'redeposit')
             / NULLIF(COUNT(DISTINCT e.player_key) FILTER (WHERE e.event_type = 'ftd'), 0), 1) AS redeposit_share_pct
FROM dw.fact_player_event e
JOIN dw.dim_campaign c ON c.campaign_key = e.campaign_key
GROUP BY c.campaign_id
ORDER BY avg_check;
