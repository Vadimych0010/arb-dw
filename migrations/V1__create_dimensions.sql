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
    account_id     VARCHAR(30) NOT NULL UNIQUE,   -- рекламний акаунт
    soc            VARCHAR(10) NOT NULL,          -- соц, з якого відкритий акаунт
    account_type   VARCHAR(20) NOT NULL,
    status         VARCHAR(10) NOT NULL CHECK (status IN ('active', 'banned'))
);

CREATE TABLE dw.dim_creative (
    creative_key   SERIAL PRIMARY KEY,
    creative_id    VARCHAR(30) NOT NULL UNIQUE,   -- тип-слот-формат-версія
    offer_id       VARCHAR(20) NOT NULL,
    version_num    SMALLINT NOT NULL,
    params         JSONB NOT NULL,                -- тип, слот, формат, текст
    designer_name  VARCHAR(100) NOT NULL,
    created_date   DATE NOT NULL
);

CREATE TABLE dw.dim_adset (
    adset_key      SERIAL PRIMARY KEY,
    adset_name     VARCHAR(80) NOT NULL UNIQUE,   -- гео_потік_соц_акаунт_кампанія_адсет
    campaign_id    VARCHAR(30) NOT NULL,
    -- ПВА / лінк / прила
    flow_type      VARCHAR(5) NOT NULL CHECK (flow_type IN ('PWA', 'link', 'app')),
    gender         VARCHAR(2) NOT NULL CHECK (gender IN ('m', 'mw')),
    age_range      VARCHAR(5) NOT NULL,
    launch_date    DATE NOT NULL,
    status         VARCHAR(10) NOT NULL CHECK (status IN ('active', 'paused')),
    pause_reason   VARCHAR(30)                    -- чому поставили на паузу
);

CREATE TABLE dw.dim_player (
    player_key       SERIAL PRIMARY KEY,
    player_id        VARCHAR(40) NOT NULL UNIQUE,
    first_visit      DATE NOT NULL,
    source_adset     VARCHAR(80) NOT NULL
);
