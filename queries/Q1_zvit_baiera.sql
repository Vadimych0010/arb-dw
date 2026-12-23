-- Q1. Звіт баєра: стата кампаній по днях (баєр і період - параметри)
SELECT to_char(full_date, 'DD.MM') AS day, campaign_id, flow_type,
       SUM(spend) AS spend, SUM(unique_visits) AS uv, SUM(registrations) AS regs, SUM(ftd_count) AS ftd,
       SUM(revenue) AS revenue,
       ROUND(100 * (SUM(revenue) - SUM(spend)) / NULLIF(SUM(spend), 0), 1) AS roi_pct,
       ROUND(SUM(spend) / NULLIF(SUM(ftd_count), 0), 2) AS ftd_cost
FROM dw.v_campaign_stats
WHERE buyer = 'Baier 2' AND full_date BETWEEN DATE '2026-12-14' AND DATE '2026-12-16'
GROUP BY full_date, campaign_id, flow_type
ORDER BY full_date, campaign_id;
