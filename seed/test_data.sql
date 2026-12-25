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
CREATE TEMP TABLE payout (offer_key INT, geo_key INT, amount NUMERIC(10,2));
INSERT INTO payout VALUES (1, 1, 220), (1, 2, 210), (2, 3, 300), (2, 4, 280), (3, 1, 180), (3, 3, 200);

INSERT INTO dw.dim_buyer (employee_id, full_name, traffic_source, hire_date) VALUES
('EMP-01', 'Baier 1', 'Facebook', DATE '2025-03-01'),
('EMP-02', 'Baier 2', 'Facebook', DATE '2025-09-15'),
('EMP-03', 'Baier 3', 'Facebook', DATE '2026-02-01');

INSERT INTO dw.dim_account (account_id, soc, account_type, status)
SELECT 'ACC' || lpad(g::text, 2, '0'), 'S' || (1 + g % 4), (ARRAY['king', 'autoreg'])[1 + g % 2],
       CASE WHEN g % 5 = 0 THEN 'banned' ELSE 'active' END
FROM generate_series(1, 12) g;

-- крео: тип-слот-формат-версія
INSERT INTO dw.dim_creative (creative_id, offer_id, version_num, params, designer_name, created_date)
SELECT concat_ws('-', x.tp, replace(x.slot, ' ', ''), x.fmt, x.ver), 'OF-10' || x.o, x.ver,
       jsonb_build_object('type', x.tp, 'slot', x.slot, 'format', x.fmt, 'text', x.txt), 'Designer 1', DATE '2026-09-20'
FROM (SELECT o, (ARRAY['Vid', 'Img'])[1 + n % 2] AS tp,
             (ARRAY['Fruit 777', 'Gold Book', 'Lucky Star', 'Red Seven', 'Football', 'Tennis'])[(o - 1) * 2 + 1 + (n / 2) % 2] AS slot,
             (ARRAY['A', 'B', 'C'])[1 + n % 3] AS fmt, 1 + n / 4 AS ver,
             (ARRAY['Бонус 200% на перший деп', 'Виграв 5000 за вечір', 'Фріспіни за реєстрацію'])[1 + n % 3] AS txt
      FROM generate_series(1, 3) o CROSS JOIN generate_series(0, 15) n) x;

INSERT INTO dw.dim_landing (landing_id, offer_id, landing_name, landing_type, language)
SELECT 'LND-' || lpad(g::text, 2, '0'), (ARRAY['OF-101','OF-102','OF-103'])[1 + g % 3],
       (ARRAY['Wheel', 'Quiz', 'Review'])[1 + g % 3] || ' ' || g, CASE WHEN g <= 3 THEN 'prelanding' ELSE 'landing' END,
       (ARRAY['pl','de','pl'])[1 + g % 3]
FROM generate_series(1, 6) g;

-- кампанії: 240 штук, у кожній від 1 до 20 адсетів. k_c - наскільки кампанія дорожча чи дешевша за середню
CREATE TEMP TABLE camp AS
SELECT c, 'camp' || CASE WHEN c < 100 THEN lpad(c::text, 2, '0') ELSE c::text END AS campaign_id,
       1 + c % 3 AS buyer_key, 1 + c % 12 AS account_key, 1 + (c / 3) % 3 AS offer_key, DATE '2026-10-01' + c / 3 AS start_date,
       LEAST(20, GREATEST(1, round(exp(random_normal(1.6, 0.7)))))::int AS n_ad, exp(random_normal(0, 0.18)) AS k_c,
       CASE WHEN random() < 0.12 THEN 0.10 ELSE 0.30 + random() * 0.40 END AS redep_rate
FROM generate_series(1, 240) c;

-- адсети: бюджети різні (більшість малі, кілька великих), uc - ціна уніка в перший день, trend - на скільки вона росте за день,
-- u2r - унік в регу, r2d - рега в FTD
CREATE TEMP TABLE m AS
SELECT row_number() OVER (ORDER BY c, a) AS adset_key, camp.*, a,
       (ARRAY['PWA', 'PWA', 'link', 'app'])[1 + (c * 7 + a / 5) % 4] AS flow_type,
       (ARRAY['m', 'm', 'mw'])[1 + a % 3] AS gender, (ARRAY['18-65', '18-65', '25-65'])[1 + (a / 3) % 3] AS age_range,
       start_date + (a - 1) / 4 AS launch_date, k_c * exp(random_normal(0, 0.35)) AS k_uc,
       exp(random_normal(0, 0.20)) AS k_u2r, exp(random_normal(0, 0.40)) AS k_r2d, exp(random_normal(0, 0.40)) AS k_ctr,
       random_normal(0.05, 0.10) AS trend, LEAST(350, GREATEST(8, exp(random_normal(3.7, 0.8)))) AS budget,
       (ARRAY[1, 1, 1, 1, 1, 2, 2, 3, 4, 5])[1 + floor(random() * 10)::int] AS n_cr
FROM camp CROSS JOIN LATERAL generate_series(1, n_ad) a;

CREATE TEMP TABLE ad AS
SELECT m.*, p.geo_key, p.amount AS cpa_rate, g.country_code,
       CASE g.geo_tier WHEN 'T1' THEN 27 ELSE 22 END * k_uc * CASE flow_type WHEN 'PWA' THEN 0.95 WHEN 'app' THEN 1.0 ELSE 1.1 END AS uc,
       LEAST(0.54 * k_u2r, 0.90) AS u2r, LEAST(0.14 * k_r2d, 0.60) AS r2d
FROM m
JOIN LATERAL (SELECT * FROM payout WHERE payout.offer_key = m.offer_key ORDER BY geo_key OFFSET (m.a % 2) LIMIT 1) p ON TRUE
JOIN dw.dim_geo g ON g.geo_key = p.geo_key;

INSERT INTO dw.dim_adset (adset_name, campaign_id, flow_type, gender, age_range, launch_date, status)
SELECT concat_ws('_', ad.country_code, ad.flow_type, ac.soc, ac.account_id, ad.campaign_id, 'ad' || ad.a, to_char(ad.launch_date, 'DD.MM')),
       ad.campaign_id, ad.flow_type, ad.gender, ad.age_range, ad.launch_date, 'active'
FROM ad JOIN dw.dim_account ac ON ac.account_key = ad.account_key
ORDER BY ad.adset_key;

-- день x адсет x крео: спенд по днях стрибає, між крео ділиться нерівно. Коли адсет вигорає, CTR падає, а унік дорожчає
CREATE TEMP TABLE days AS
SELECT ad.*, n, launch_date + n AS dt, budget * exp(random_normal(0, 0.45)) AS day_spend, random() AS r_stop
FROM ad CROSS JOIN LATERAL generate_series(0, LEAST(20, DATE '2026-12-20' - launch_date)) n;

CREATE TEMP TABLE raw AS
SELECT x.*, uc * exp(trend * n) / k_cr AS uc_day,
       round((day_spend * w / SUM(w) OVER (PARTITION BY adset_key, n))::numeric, 2) + 0.5 AS spend,
       CASE WHEN country_code IN ('DE', 'AT') THEN 52 ELSE 42 END * exp(random_normal(0, 0.30)) AS cpm,
       LEAST(0.45, 0.16 * k_ctr / sqrt(k_uc) * exp(random_normal(0, 0.15) - 0.8 * trend * n)) AS ctr
FROM (SELECT d.*, cr.creative_key, cr.k_cr, ln.landing_key, exp(random_normal(0, 0.7)) AS w
      FROM days d
      JOIN LATERAL (SELECT creative_key, 0.80 + 0.40 * ((creative_key * 5) % 16) / 15.0 AS k_cr
                    FROM dw.dim_creative WHERE offer_id = 'OF-10' || d.offer_key
                    ORDER BY (creative_key * 7 + d.adset_key * 5) % 16, creative_key LIMIT d.n_cr) cr ON TRUE
      JOIN LATERAL (SELECT landing_key FROM dw.dim_landing WHERE offer_id = 'OF-10' || d.offer_key
                    ORDER BY landing_key OFFSET (d.a / 2 % 2) LIMIT 1) ln ON TRUE) x;

CREATE TEMP TABLE day_all AS
SELECT row_number() OVER (ORDER BY dt, adset_key, creative_key) AS row_id, raw.*, x.imp, round(x.imp * ctr)::int AS clk
FROM raw CROSS JOIN LATERAL (SELECT round(spend / cpm * 1000)::int AS imp) x;

-- унік приходить з кліка, далі унік - рега - FTD (частина FTD приходить через 1-4 дні)
CREATE TEMP TABLE pl_all AS
SELECT 'PL-' || row_id || '-' || i AS player_id, z.*, z.is_reg AND random() < z.r2d AS is_ftd,
       CASE WHEN random() < 0.12 THEN 1 + floor(random() * 4)::int ELSE 0 END AS late_days
FROM (SELECT y.*, random() < y.u2r AS is_reg
      FROM (SELECT t.*, i, random() AS r, LEAST(t.clk, ceil(3 * t.spend / t.uc_day)::int + 5) AS tries
            FROM day_all t CROSS JOIN LATERAL generate_series(1, LEAST(t.clk, ceil(3 * t.spend / t.uc_day)::int + 5)) i) y
      WHERE y.r < y.spend / y.uc_day / y.tries) z;

-- баєр щодня вирішує, чи лишати адсет: без уніків майже завжди вимикає, дорогі частіше вимикає, добрі лишає
CREATE TEMP TABLE alive AS
SELECT adset_key, n, COALESCE(bool_and(r_stop < p_stay) OVER (PARTITION BY adset_key ORDER BY n ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING), TRUE) AS ok
FROM (SELECT t.*, CASE WHEN uv = 0 THEN 0.35 WHEN ftd > 0 AND sp <= ftd * cpa_rate THEN 0.92
                       WHEN sp <= 15 * uv AND sp <= 30 * GREATEST(reg, 1) THEN 0.88 ELSE 0.60 END AS p_stay
      FROM (SELECT adset_key, n, r_stop, cpa_rate, SUM(s) OVER w AS sp, SUM(u) OVER w AS uv, SUM(g) OVER w AS reg, SUM(f) OVER w AS ftd
            FROM (SELECT d.adset_key, d.n, d.r_stop, d.cpa_rate, d.s, COALESCE(p.u, 0) AS u, COALESCE(p.g, 0) AS g, COALESCE(p.f, 0) AS f
                  FROM (SELECT adset_key, n, r_stop, cpa_rate, SUM(spend) AS s FROM day_all GROUP BY 1, 2, 3, 4) d
                  LEFT JOIN (SELECT adset_key, n, count(*) AS u, count(*) FILTER (WHERE is_reg) AS g, count(*) FILTER (WHERE is_ftd) AS f
                             FROM pl_all GROUP BY 1, 2) p USING (adset_key, n)) q
            WINDOW w AS (PARTITION BY adset_key ORDER BY n)) t) z;

CREATE TEMP TABLE day_ad AS SELECT t.* FROM day_all t JOIN alive USING (adset_key, n) WHERE alive.ok;
CREATE TEMP TABLE pl0 AS SELECT p.* FROM pl_all p JOIN alive USING (adset_key, n) WHERE alive.ok ORDER BY row_id, i;

INSERT INTO dw.fact_campaign_daily
SELECT to_char(t.dt, 'YYYYMMDD')::int, t.adset_key, t.creative_key, t.account_key, t.buyer_key, t.geo_key, t.landing_key, t.offer_key,
       t.imp, t.clk, COALESCE(p.uv, 0), COALESCE(p.reg, 0), COALESCE(p.ftd, 0), COALESCE(p.late, 0), t.spend,
       COALESCE(p.ftd + p.late, 0) * t.cpa_rate
FROM day_ad t
LEFT JOIN (SELECT row_id, count(*) AS uv, count(*) FILTER (WHERE is_reg) AS reg,
                  count(*) FILTER (WHERE is_ftd AND late_days = 0) AS ftd, count(*) FILTER (WHERE is_ftd AND late_days > 0) AS late
           FROM pl0 GROUP BY row_id) p USING (row_id);

-- статуси: пороги баєра - унік до 15, рега до 30
UPDATE dw.dim_adset s
SET status = 'paused',
    pause_reason = CASE WHEN f.regs = 0 THEN 'без рег'
                        WHEN f.spend > 15 * f.uv THEN 'дорогий унік'
                        WHEN f.spend > 30 * f.regs THEN 'дорога рега'
                        WHEN f.ftd = 0 OR f.spend > f.revenue THEN 'погані результати'
                        ELSE 'просів за останні дні' END
FROM (SELECT adset_key, max(date_key) AS last_day, sum(spend) AS spend, sum(unique_visits) AS uv,
             sum(registrations) AS regs, sum(ftd_count + ftd_late) AS ftd, sum(revenue) AS revenue
      FROM dw.fact_campaign_daily GROUP BY adset_key) f
WHERE f.adset_key = s.adset_key AND f.last_day < 20261220;

-- гравці = унікальні відвідувачі, їх події (постбеки): visit, registration, ftd, redeposit
INSERT INTO dw.dim_player (player_id, first_visit, source_adset)
SELECT p.player_id, p.dt, s.adset_name FROM pl0 p JOIN dw.dim_adset s ON s.adset_key = p.adset_key;

CREATE TEMP TABLE pl AS
SELECT d.player_key, p.* FROM pl0 p JOIN dw.dim_player d USING (player_id);

CREATE SEQUENCE ev_seq;
INSERT INTO dw.fact_player_event
SELECT nextval('ev_seq'), to_char(dt, 'YYYYMMDD')::int, player_key, adset_key, geo_key, offer_key,
       e.event_type, 0, 0, dt + e.t
FROM pl
CROSS JOIN LATERAL (VALUES ('visit', TIME '10:00', TRUE), ('registration', TIME '10:10', pl.is_reg)) e(event_type, t, ok)
WHERE e.ok;

INSERT INTO dw.fact_player_event
SELECT nextval('ev_seq'), to_char(dt + late_days, 'YYYYMMDD')::int, player_key, adset_key, geo_key, offer_key,
       'ftd', (ARRAY[20, 20, 20, 25, 25, 30, 30, 40, 50, 50, 100, 200])[1 + floor(random() * 12)::int], cpa_rate, dt + late_days + TIME '12:00'
FROM pl WHERE is_ftd;

INSERT INTO dw.fact_player_event
SELECT nextval('ev_seq'), to_char(dd, 'YYYYMMDD')::int, player_key, adset_key, geo_key, offer_key,
       'redeposit', (ARRAY[20, 25, 30, 50, 50, 70, 100, 100, 150, 200, 300, 500])[1 + floor(random() * 12)::int], 0, dd + TIME '18:00'
FROM pl
CROSS JOIN LATERAL generate_series(1, 3) k
CROSS JOIN LATERAL (SELECT LEAST(dt + late_days + k * 5, DATE '2026-12-31') AS dd) x
WHERE is_ftd AND random() < redep_rate / k;

ANALYZE;
