-- V1: виміри сховища (схема "зірка")
CREATE SCHEMA IF NOT EXISTS dw;

CREATE TABLE dw.dim_date (
    date_key     INTEGER PRIMARY KEY,          -- YYYYMMDD
    full_date    DATE NOT NULL UNIQUE,
    day_of_month SMALLINT NOT NULL,
    month_num    SMALLINT NOT NULL,
    month_name   VARCHAR(12) NOT NULL,
    quarter_num  SMALLINT NOT NULL,
    year_num     SMALLINT NOT NULL,
    iso_week     SMALLINT NOT NULL,
    day_of_week  SMALLINT NOT NULL,            -- 1 = понеділок
    is_weekend   BOOLEAN NOT NULL
);

CREATE TABLE dw.dim_offer (
    offer_key      SERIAL PRIMARY KEY,
    offer_id       VARCHAR(20) NOT NULL UNIQUE,
    offer_name     VARCHAR(100) NOT NULL,
    vertical       VARCHAR(30) NOT NULL,
    partner_name   VARCHAR(100) NOT NULL,
    payout_model   VARCHAR(10) NOT NULL CHECK (payout_model IN ('CPA', 'RevShare', 'Hybrid'))
);

CREATE TABLE dw.dim_geo (
    geo_key        SERIAL PRIMARY KEY,
    country_code   CHAR(2) NOT NULL UNIQUE,
    country_name   VARCHAR(50) NOT NULL,
    geo_tier       VARCHAR(5) NOT NULL CHECK (geo_tier IN ('T1', 'T2', 'T3'))
);

CREATE TABLE dw.dim_landing (
    landing_key    SERIAL PRIMARY KEY,
    landing_id     VARCHAR(20) NOT NULL UNIQUE,
    offer_id       VARCHAR(20) NOT NULL,
    landing_name   VARCHAR(100) NOT NULL,
    landing_type   VARCHAR(12) NOT NULL CHECK (landing_type IN ('prelanding', 'landing')),
    language       CHAR(2) NOT NULL
);

CREATE TABLE dw.dim_buyer (
    buyer_key       SERIAL PRIMARY KEY,
    employee_id     VARCHAR(20) NOT NULL UNIQUE,
    full_name       VARCHAR(100) NOT NULL,
    traffic_source  VARCHAR(30) NOT NULL,
    hire_date       DATE NOT NULL
);

CREATE TABLE dw.dim_account (
    account_key    SERIAL PRIMARY KEY,
    account_id     VARCHAR(30) NOT NULL UNIQUE,
    geo            CHAR(2) NOT NULL,
    account_type   VARCHAR(20) NOT NULL,
    prepared_by    VARCHAR(100) NOT NULL,
    warmup_cost    NUMERIC(10,2) NOT NULL,
    status         VARCHAR(10) NOT NULL CHECK (status IN ('active', 'banned'))
);

CREATE TABLE dw.dim_creative (
    creative_key   SERIAL PRIMARY KEY,
    creative_id    VARCHAR(30) NOT NULL UNIQUE,
    offer_id       VARCHAR(20) NOT NULL,
    version_num    SMALLINT NOT NULL,
    creative_type  VARCHAR(10) NOT NULL CHECK (creative_type IN ('video', 'image')),
    designer_name  VARCHAR(100) NOT NULL,
    request_id     VARCHAR(20) NOT NULL,       -- ТЗ, за яким зроблено креатив
    created_date   DATE NOT NULL
);

CREATE TABLE dw.dim_campaign (
    campaign_key    SERIAL PRIMARY KEY,
    campaign_id     VARCHAR(30) NOT NULL UNIQUE,
    campaign_name   VARCHAR(100) NOT NULL,
    traffic_source  VARCHAR(30) NOT NULL,
    flow_type       VARCHAR(5) NOT NULL CHECK (flow_type IN ('PWA', 'link', 'app')),  -- ПВА / лінк / прила
    launch_date     DATE NOT NULL,
    status          VARCHAR(10) NOT NULL CHECK (status IN ('active', 'scaled', 'stopped'))
);

CREATE TABLE dw.dim_player (
    player_key       SERIAL PRIMARY KEY,
    player_id        VARCHAR(40) NOT NULL UNIQUE,
    reg_date         DATE NOT NULL,
    source_campaign  VARCHAR(30) NOT NULL
);
