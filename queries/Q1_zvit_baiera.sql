-- Q1. Звіт баєра: стата кампаній по днях (баєр, період і мінімальний спенд - параметри)
SELECT to_char(full_date, 'DD.MM') AS day, campaign_id,
       SUM(spend) AS spend, SUM(unique_visits) AS uv, SUM(registrations) AS regs,
       SUM(ftd_count) AS ftd, SUM(ftd_late) AS ftd_late,
       ROUND(SUM(spend) / NULLIF(SUM(unique_visits), 0), 2) AS uv_cost,
       ROUND(SUM(spend) / NULLIF(SUM(registrations), 0), 2) AS reg_cost,
       ROUND(SUM(spend) / NULLIF(SUM(ftd_count + ftd_late), 0), 2) AS ftd_cost
FROM dw.v_campaign_stats
WHERE buyer = 'Baier 2' AND full_date BETWEEN DATE '2026-11-24' AND DATE '2026-11-26'
GROUP BY full_date, campaign_id
HAVING SUM(spend) >= 100
ORDER BY full_date, campaign_id;
