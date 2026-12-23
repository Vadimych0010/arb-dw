-- Тестові дані для перевірки структури і запитів (згенеровані, не реальні)
SELECT setseed(0.42);

INSERT INTO dw.dim_date
SELECT to_char(d, 'YYYYMMDD')::int, d, extract(day FROM d), extract(month FROM d),
       to_char(d, 'TMMonth'), extract(quarter FROM d), extract(year FROM d),
       extract(week FROM d), extract(isodow FROM d), extract(isodow FROM d) IN (6, 7)
FROM generate_series(DATE '2026-10-01', DATE '2026-12-31', INTERVAL '1 day') AS d;

INSERT INTO dw.dim_offer (offer_id, offer_name, vertical, partner_name, payout_model) VALUES
('OF-101', 'Casino A', 'gambling', 'Partner One', 'CPA'),
('OF-102', 'Casino B', 'gambling', 'Partner One', 'CPA'),
('OF-103', 'Betting C', 'betting', 'Partner Two', 'Hybrid');

INSERT INTO dw.dim_geo (country_code, country_name, geo_tier) VALUES
('PL', 'Poland', 'T2'), ('CZ', 'Czechia', 'T2'), ('DE', 'Germany', 'T1'), ('AT', 'Austria', 'T1');

-- ставка за FTD по оферу і гео
CREATE TEMP TABLE payout (offer_id VARCHAR(20), geo CHAR(2), amount NUMERIC(10,2));
INSERT INTO payout VALUES ('OF-101', 'PL', 120), ('OF-101', 'CZ', 110), ('OF-102', 'DE', 160),
                          ('OF-102', 'AT', 150), ('OF-103', 'PL', 90), ('OF-103', 'DE', 100);

INSERT INTO dw.dim_buyer (employee_id, full_name, traffic_source, hire_date) VALUES
('EMP-01', 'Baier 1', 'Facebook', DATE '2025-03-01'),
('EMP-02', 'Baier 2', 'Facebook', DATE '2025-09-15'),
('EMP-03', 'Baier 3', 'Google', DATE '2026-02-01');

INSERT INTO dw.dim_account (account_id, geo, account_type, prepared_by, warmup_cost, status)
SELECT 'ACC-' || lpad(g::text, 3, '0'), (ARRAY['PL','DE','CZ'])[1 + g % 3], (ARRAY['king','autoreg'])[1 + g % 2],
       'Tech 1', 35 + g * 2, CASE WHEN g % 5 = 0 THEN 'banned' ELSE 'active' END
FROM generate_series(1, 12) g;

INSERT INTO dw.dim_creative (creative_id, offer_id, version_num, creative_type, designer_name, request_id, created_date)
SELECT 'CR-' || lpad(g::text, 3, '0'), (ARRAY['OF-101','OF-102','OF-103'])[1 + g % 3], 1 + g / 7,
       (ARRAY['video','image'])[1 + g % 2], 'Designer 1', 'TZ-' || (1 + g / 3), DATE '2026-10-01' + g * 2
FROM generate_series(1, 18) g;

INSERT INTO dw.dim_landing (landing_id, offer_id, landing_name, landing_type, language)
SELECT 'LND-' || lpad(g::text, 2, '0'), (ARRAY['OF-101','OF-102','OF-103'])[1 + g % 3],
       (ARRAY['Wheel', 'Quiz', 'Review'])[1 + g % 3] || ' ' || g, CASE WHEN g <= 3 THEN 'prelanding' ELSE 'landing' END,
       (ARRAY['pl','de','pl'])[1 + g % 3]
FROM generate_series(1, 6) g;

INSERT INTO dw.dim_campaign (campaign_id, campaign_name, traffic_source, flow_type, launch_date, status)
SELECT 'CMP-' || lpad(g::text, 3, '0'), 'Campaign ' || g, CASE WHEN g % 3 = 0 THEN 'Google' ELSE 'Facebook' END,
       (ARRAY['PWA','link','app'])[1 + (g / 2) % 3],
       DATE '2026-10-01' + g * 4, CASE WHEN g IN (2, 7) THEN 'scaled' WHEN g IN (4, 9) THEN 'stopped' ELSE 'active' END
FROM generate_series(1, 12) g;

-- кожна кампанія: 1 офер, 1 баєр, 1 акаунт, 2 гео, 2 креативи, 2 ленди; quality задає різну конверсію
CREATE TEMP TABLE map AS
SELECT c.campaign_key, 1 + (c.campaign_key - 1) % 3 AS offer_key, 1 + (c.campaign_key - 1) % 3 AS buyer_key,
       c.campaign_key AS account_key, c.launch_date, c.flow_type,
       (ARRAY[1.10, 1.45, 0.95, 0.70, 1.25, 1.00, 1.55, 1.35, 0.60, 1.15, 1.30, 0.85])[c.campaign_key] AS quality,
       CASE WHEN c.campaign_key IN (3, 8) THEN 0.10 ELSE 0.35 + (c.campaign_key % 4) * 0.08 END AS redep_rate
FROM dw.dim_campaign c;

CREATE TEMP TABLE raw AS
SELECT to_char(d, 'YYYYMMDD')::int AS date_key, m.campaign_key, g.geo_key, cr.creative_key, ln.landing_key,
       m.offer_key, m.buyer_key, m.account_key, p.amount AS payout_amount,
       m.quality * (0.85 + 0.3 * (cr.rn - 1)) * (0.9 + 0.2 * (ln.rn - 1))
         * CASE m.flow_type WHEN 'app' THEN 1.15 WHEN 'PWA' THEN 1.05 ELSE 0.85 END AS q,
       (3500 + random() * 3000)::bigint AS imp,
       0.010 + random() * 0.008 AS ctr, 0.04 + random() * 0.03 AS cr_reg, 0.10 + random() * 0.06 AS cr_ftd,
       CASE WHEN gg.geo_tier = 'T1' THEN 10 ELSE 7 END + random() * 4 AS cpm
FROM map m
JOIN dw.dim_offer o ON o.offer_key = m.offer_key
JOIN payout p ON p.offer_id = o.offer_id
JOIN dw.dim_geo gg ON gg.country_code = p.geo
JOIN LATERAL (SELECT gg.geo_key) g ON TRUE
JOIN LATERAL (SELECT creative_key, row_number() OVER (ORDER BY creative_key) AS rn
              FROM dw.dim_creative WHERE offer_id = o.offer_id ORDER BY creative_key
              OFFSET ((m.campaign_key - 1) / 3 % 3) * 2 LIMIT 2) cr ON TRUE
JOIN LATERAL (SELECT landing_key, row_number() OVER (ORDER BY landing_key) AS rn
              FROM dw.dim_landing WHERE offer_id = o.offer_id) ln ON TRUE
CROSS JOIN LATERAL generate_series(m.launch_date, LEAST(m.launch_date + 45, DATE '2026-12-20'), INTERVAL '1 day') d;

INSERT INTO dw.fact_campaign_daily
SELECT date_key, campaign_key, geo_key, creative_key, landing_key, offer_key, buyer_key, account_key,
       imp, clk, reg, ftd, ROUND((imp * cpm / 1000)::numeric, 2), ftd * payout_amount
FROM raw
CROSS JOIN LATERAL (SELECT (imp * ctr)::int AS clk) a
CROSS JOIN LATERAL (SELECT round(clk * cr_reg)::int AS reg) b
CROSS JOIN LATERAL (SELECT floor(reg * cr_ftd * q + random())::int AS ftd) c;

-- гравці і їх події (постбеки)
INSERT INTO dw.dim_player (player_id, reg_date, source_campaign)
SELECT 'PL-' || f.date_key || '-' || f.campaign_key || '-' || f.geo_key || '-' || f.creative_key || '-' || f.landing_key || '-' || n,
       d.full_date, c.campaign_id
FROM dw.fact_campaign_daily f
JOIN dw.dim_date d ON d.date_key = f.date_key
JOIN dw.dim_campaign c ON c.campaign_key = f.campaign_key
CROSS JOIN LATERAL generate_series(1, f.ftd_count) n;

CREATE TEMP TABLE pl AS
SELECT p.player_key, c.campaign_key, m.offer_key, split_part(p.player_id, '-', 4)::int AS geo_key,
       m.redep_rate, p.reg_date, pa.amount AS payout_amount
FROM dw.dim_player p
JOIN dw.dim_campaign c ON c.campaign_id = p.source_campaign
JOIN map m ON m.campaign_key = c.campaign_key
JOIN dw.dim_offer o ON o.offer_key = m.offer_key
JOIN dw.dim_geo g ON g.geo_key = split_part(p.player_id, '-', 4)::int
JOIN payout pa ON pa.offer_id = o.offer_id AND pa.geo = g.country_code;

CREATE SEQUENCE ev_seq;
INSERT INTO dw.fact_player_event
SELECT nextval('ev_seq'), to_char(reg_date, 'YYYYMMDD')::int, player_key, campaign_key, geo_key, offer_key,
       'ftd', ROUND((20 + random() * 60)::numeric, 2), payout_amount, reg_date + TIME '12:00'
FROM pl;

INSERT INTO dw.fact_player_event
SELECT nextval('ev_seq'), to_char(dd, 'YYYYMMDD')::int, player_key, campaign_key, geo_key, offer_key,
       'redeposit', ROUND((30 + random() * 120)::numeric, 2), 0, dd + TIME '18:00'
FROM pl
CROSS JOIN LATERAL generate_series(1, 3) k
CROSS JOIN LATERAL (SELECT LEAST(reg_date + k * 5, DATE '2026-12-31') AS dd) x
WHERE random() < redep_rate / k;
