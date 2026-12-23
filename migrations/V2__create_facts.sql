-- V2: таблиці фактів, партиції по місяцях
CREATE TABLE dw.fact_campaign_daily (
    date_key       INTEGER NOT NULL REFERENCES dw.dim_date (date_key),
    campaign_key   INTEGER NOT NULL REFERENCES dw.dim_campaign (campaign_key),
    geo_key        INTEGER NOT NULL REFERENCES dw.dim_geo (geo_key),
    creative_key   INTEGER NOT NULL REFERENCES dw.dim_creative (creative_key),
    landing_key    INTEGER NOT NULL REFERENCES dw.dim_landing (landing_key),
    offer_key      INTEGER NOT NULL REFERENCES dw.dim_offer (offer_key),
    buyer_key      INTEGER NOT NULL REFERENCES dw.dim_buyer (buyer_key),
    account_key    INTEGER NOT NULL REFERENCES dw.dim_account (account_key),
    impressions    BIGINT NOT NULL DEFAULT 0,
    clicks         INTEGER NOT NULL DEFAULT 0,
    unique_visits  INTEGER NOT NULL DEFAULT 0,
    registrations  INTEGER NOT NULL DEFAULT 0,
    ftd_count      INTEGER NOT NULL DEFAULT 0,
    spend          NUMERIC(12,2) NOT NULL DEFAULT 0,   -- з API рекламної мережі
    revenue        NUMERIC(12,2) NOT NULL DEFAULT 0,   -- FTD x ставка CPA офера
    PRIMARY KEY (date_key, campaign_key, geo_key, creative_key, landing_key)
) PARTITION BY RANGE (date_key);

CREATE TABLE dw.fact_player_event (
    event_id        BIGINT NOT NULL,
    date_key        INTEGER NOT NULL REFERENCES dw.dim_date (date_key),
    player_key      INTEGER NOT NULL REFERENCES dw.dim_player (player_key),
    campaign_key    INTEGER NOT NULL REFERENCES dw.dim_campaign (campaign_key),
    geo_key         INTEGER NOT NULL REFERENCES dw.dim_geo (geo_key),
    offer_key       INTEGER NOT NULL REFERENCES dw.dim_offer (offer_key),
    event_type      VARCHAR(12) NOT NULL CHECK (event_type IN ('visit', 'registration', 'ftd', 'redeposit')),
    deposit_amount  NUMERIC(12,2) NOT NULL DEFAULT 0,
    payout          NUMERIC(12,2) NOT NULL DEFAULT 0,  -- ставка CPA офера, тільки для ftd
    event_ts        TIMESTAMP NOT NULL,
    PRIMARY KEY (event_id, date_key)
) PARTITION BY RANGE (date_key);

CREATE TABLE dw.fact_campaign_daily_2026_10 PARTITION OF dw.fact_campaign_daily FOR VALUES FROM (20261001) TO (20261101);
CREATE TABLE dw.fact_campaign_daily_2026_11 PARTITION OF dw.fact_campaign_daily FOR VALUES FROM (20261101) TO (20261201);
CREATE TABLE dw.fact_campaign_daily_2026_12 PARTITION OF dw.fact_campaign_daily FOR VALUES FROM (20261201) TO (20270101);
CREATE TABLE dw.fact_campaign_daily_default PARTITION OF dw.fact_campaign_daily DEFAULT;

CREATE TABLE dw.fact_player_event_2026_10 PARTITION OF dw.fact_player_event FOR VALUES FROM (20261001) TO (20261101);
CREATE TABLE dw.fact_player_event_2026_11 PARTITION OF dw.fact_player_event FOR VALUES FROM (20261101) TO (20261201);
CREATE TABLE dw.fact_player_event_2026_12 PARTITION OF dw.fact_player_event FOR VALUES FROM (20261201) TO (20270101);
CREATE TABLE dw.fact_player_event_default PARTITION OF dw.fact_player_event DEFAULT;
