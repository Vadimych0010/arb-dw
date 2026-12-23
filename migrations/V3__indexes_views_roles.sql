-- V3: індекси, вітрини, ролі доступу
CREATE INDEX ix_fcd_campaign ON dw.fact_campaign_daily (campaign_key);
CREATE INDEX ix_fcd_offer    ON dw.fact_campaign_daily (offer_key, geo_key);
CREATE INDEX ix_fcd_buyer    ON dw.fact_campaign_daily (buyer_key);
CREATE INDEX ix_fcd_creative ON dw.fact_campaign_daily (creative_key);
CREATE INDEX ix_fpe_player   ON dw.fact_player_event (player_key);
CREATE INDEX ix_fpe_campaign ON dw.fact_player_event (campaign_key, event_type);

-- вітрина "велика база": факт з розшифрованими вимірами, з неї будують зведені
CREATE VIEW dw.v_campaign_stats AS
SELECT d.full_date, b.full_name AS buyer, c.campaign_id, c.flow_type, c.traffic_source,
       g.country_code AS geo, o.offer_name, k.creative_id, l.landing_id,
       f.impressions, f.clicks, f.unique_visits, f.registrations, f.ftd_count, f.spend, f.revenue
FROM dw.fact_campaign_daily f
JOIN dw.dim_date d     ON d.date_key = f.date_key
JOIN dw.dim_buyer b    ON b.buyer_key = f.buyer_key
JOIN dw.dim_campaign c ON c.campaign_key = f.campaign_key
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
