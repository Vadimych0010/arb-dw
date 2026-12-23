-- Q1b. Той самий звіт баєра: розбивка кампанії по гео, крео і ленду
SELECT geo, creative_id, landing_id,
       SUM(spend) AS spend, SUM(clicks) AS clicks, SUM(ftd_count) AS ftd, SUM(revenue) AS revenue,
       ROUND(100 * (SUM(revenue) - SUM(spend)) / NULLIF(SUM(spend), 0), 1) AS roi_pct,
       ROUND(100.0 * SUM(ftd_count) / NULLIF(SUM(clicks), 0), 2) AS cr_ftd_pct
FROM dw.v_campaign_stats
WHERE campaign_id = 'CMP-011'
GROUP BY geo, creative_id, landing_id
ORDER BY roi_pct DESC;
