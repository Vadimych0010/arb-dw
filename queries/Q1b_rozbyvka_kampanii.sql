-- Q1b. Той самий звіт баєра: розбивка кампанії по крео, метрики воронки
SELECT creative_id,
       SUM(spend) AS spend,
       ROUND(1000 * SUM(spend) / NULLIF(SUM(impressions), 0), 2) AS cpm,
       ROUND(SUM(spend) / NULLIF(SUM(clicks), 0), 2) AS cpc,
       ROUND(100.0 * SUM(clicks) / NULLIF(SUM(impressions), 0), 2) AS ctr,
       ROUND(100.0 * SUM(unique_visits) / NULLIF(SUM(clicks), 0), 2) AS click2uv,
       ROUND(100.0 * SUM(registrations) / NULLIF(SUM(clicks), 0), 2) AS click2reg,
       ROUND(100.0 * SUM(ftd_count + ftd_late) / NULLIF(SUM(registrations), 0), 1) AS reg2dep,
       ROUND(SUM(spend) / NULLIF(SUM(ftd_count + ftd_late), 0), 2) AS ftd_cost
FROM dw.v_campaign_stats
WHERE campaign_id = 'camp19'
GROUP BY creative_id
ORDER BY ftd_cost;
