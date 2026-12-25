-- V3: індекси, вітрини, ролі доступу
CREATE INDEX ix_fcd_adset    ON dw.fact_campaign_daily (adset_key);
CREATE INDEX ix_fcd_offer    ON dw.fact_campaign_daily (offer_key, geo_key);
CREATE INDEX ix_fcd_buyer    ON dw.fact_campaign_daily (buyer_key);
CREATE INDEX ix_fcd_creative ON dw.fact_campaign_daily (creative_key);
CREATE INDEX ix_fpe_player   ON dw.fact_player_event (player_key);
CREATE INDEX ix_fpe_adset    ON dw.fact_player_event (adset_key, event_type);

-- вітрина "велика база": факт з розшифрованими вимірами, з неї будують зведені
CREATE VIEW dw.v_campaign_stats AS
SELECT d.full_date, b.full_name AS buyer, g.country_code AS geo, s.flow_type, a.soc, a.account_id,
       s.campaign_id, s.adset_name, s.gender, s.age_range, s.launch_date, s.status, s.pause_reason,
       k.creative_id, k.params ->> 'type' AS creo_type, k.params ->> 'slot' AS slot, k.params ->> 'format' AS creo_format,
       l.landing_id, o.offer_name,
       f.impressions, f.clicks, f.unique_visits, f.registrations, f.ftd_count, f.ftd_late, f.spend, f.revenue
FROM dw.fact_campaign_daily f
JOIN dw.dim_date d     ON d.date_key = f.date_key
JOIN dw.dim_buyer b    ON b.buyer_key = f.buyer_key
JOIN dw.dim_adset s    ON s.adset_key = f.adset_key
JOIN dw.dim_account a  ON a.account_key = f.account_key
JOIN dw.dim_geo g      ON g.geo_key = f.geo_key
JOIN dw.dim_offer o    ON o.offer_key = f.offer_key
JOIN dw.dim_creative k ON k.creative_key = f.creative_key
JOIN dw.dim_landing l  ON l.landing_key = f.landing_key;

-- RBAC: права на ролі, а не на людей
CREATE ROLE dw_engineer NOLOGIN;
CREATE ROLE dw_analyst  NOLOGIN;
CREATE ROLE dw_head     NOLOGIN;
GRANT USAGE ON SCHEMA dw TO dw_engineer, dw_analyst, dw_head;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA dw TO dw_engineer;
GRANT SELECT ON dw.v_campaign_stats TO dw_analyst;
GRANT SELECT ON ALL TABLES IN SCHEMA dw TO dw_head;
