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

-- ставка CPA, яку дає офер за FTD, по гео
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

INSERT INTO dw.dim_creative (creative_id, offer_id, version_num, params, designer_name, request_id, created_date)
SELECT 'CR-' || lpad(g::text, 3, '0'), (ARRAY['OF-101','OF-102','OF-103'])[1 + g % 3], 1 + g / 7,
       jsonb_build_object('format', (ARRAY['video','image'])[1 + g % 2],
                          'text', (ARRAY['Бонус 200% на перший деп', 'Виграв 5000 за вечір', 'Фріспіни за реєстрацію'])[1 + (g / 2) % 3],
                          'slot', CASE WHEN g % 3 = 2 THEN NULL ELSE (ARRAY['Fruit 777', 'Gold Book', 'Wild Wolf'])[1 + (g / 3) % 3] END),
       'Designer 1', 'TZ-' || (1 + g / 3), DATE '2026-10-01' + g * 2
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
       m.offer_key, m.buyer_key, m.account_key, p.amount AS cpa_rate,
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
       imp, clk, uv, reg, ftd, ROUND((imp * cpm / 1000)::numeric, 2), ftd * cpa_rate
FROM raw
CROSS JOIN LATERAL (SELECT (imp * ctr)::int AS clk) a
CROSS JOIN LATERAL (SELECT round(clk * (0.80 + random() * 0.10))::int AS uv) u
CROSS JOIN LATERAL (SELECT round(uv * cr_reg * 1.15)::int AS reg) b
CROSS JOIN LATERAL (SELECT LEAST(reg, floor(reg * cr_ftd * q + random())::int) AS ftd) c;

-- гравці = унікальні відвідувачі, їх події (постбеки): visit, registration, ftd, redeposit
CREATE TEMP TABLE pl0 AS
SELECT 'PL-' || f.date_key || '-' || f.campaign_key || '-' || f.geo_key || '-' || f.creative_key || '-' || f.landing_key || '-' || n AS player_id,
       f.date_key, d.full_date, f.campaign_key, f.geo_key, f.offer_key, pa.amount AS cpa_rate, m.redep_rate,
       n <= f.registrations AS is_reg, n <= f.ftd_count AS is_ftd
FROM dw.fact_campaign_daily f
JOIN dw.dim_date d ON d.date_key = f.date_key
JOIN dw.dim_geo g ON g.geo_key = f.geo_key
JOIN dw.dim_offer o ON o.offer_key = f.offer_key
JOIN payout pa ON pa.offer_id = o.offer_id AND pa.geo = g.country_code
JOIN map m ON m.campaign_key = f.campaign_key
CROSS JOIN LATERAL generate_series(1, f.unique_visits) n;

INSERT INTO dw.dim_player (player_id, first_visit, source_campaign)
SELECT p.player_id, p.full_date, c.campaign_id
FROM pl0 p JOIN dw.dim_campaign c ON c.campaign_key = p.campaign_key;

CREATE TEMP TABLE pl AS
SELECT d.player_key, p.* FROM pl0 p JOIN dw.dim_player d USING (player_id);

CREATE SEQUENCE ev_seq;
INSERT INTO dw.fact_player_event
SELECT nextval('ev_seq'), date_key, player_key, campaign_key, geo_key, offer_key,
       e.event_type, 0, 0, full_date + e.t
FROM pl
CROSS JOIN LATERAL (VALUES ('visit', TIME '10:00', TRUE), ('registration', TIME '10:10', pl.is_reg)) e(event_type, t, ok)
WHERE e.ok;

INSERT INTO dw.fact_player_event
SELECT nextval('ev_seq'), date_key, player_key, campaign_key, geo_key, offer_key,
       'ftd', ROUND((20 + random() * 60)::numeric, 2), cpa_rate, full_date + TIME '12:00'
FROM pl WHERE is_ftd;

INSERT INTO dw.fact_player_event
SELECT nextval('ev_seq'), to_char(dd, 'YYYYMMDD')::int, player_key, campaign_key, geo_key, offer_key,
       'redeposit', ROUND((30 + random() * 120)::numeric, 2), 0, dd + TIME '18:00'
FROM pl
CROSS JOIN LATERAL generate_series(1, 3) k
CROSS JOIN LATERAL (SELECT LEAST(full_date + k * 5, DATE '2026-12-31') AS dd) x
WHERE is_ftd AND random() < redep_rate / k;
