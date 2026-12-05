-- ============================================
-- ФАЙЛ: 01_tables_core.sql
-- НАЗНАЧЕНИЕ: Базовые справочники и фундаментальные таблицы
-- ============================================

-- ============================================
-- ВАЛЮТЫ
-- ============================================
CREATE TABLE currency (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    code VARCHAR(4) UNIQUE NOT NULL,
    name VARCHAR(50) NOT NULL,
    symbol VARCHAR(10),
    is_crypto BOOLEAN DEFAULT FALSE,
    is_base_currency BOOLEAN DEFAULT FALSE,
    decimal_places SMALLINT DEFAULT 2,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE currency IS 'Валюты, поддерживаемые системой';
COMMENT ON COLUMN currency.code IS 'Код валюты (RUB, USD, EUR, COIN)';
COMMENT ON COLUMN currency.is_crypto IS 'Флаг виртуальной/криптовалюты';
COMMENT ON COLUMN currency.is_base_currency IS 'Базовая валюта платформы (COIN)';
COMMENT ON COLUMN currency.decimal_places IS 'Количество знаков после запятой';

-- ============================================
-- ТИПЫ РЕГИОНОВ
-- ============================================
CREATE TABLE region_types (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    code VARCHAR(20) UNIQUE NOT NULL,
    name_ru VARCHAR(50) NOT NULL,
    name_en VARCHAR(50) NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE region_types IS 'Типы административно-территориальных единиц верхнего уровня';
COMMENT ON COLUMN region_types.code IS 'state, province, oblast, krai, republic';

-- ============================================
-- ТИПЫ РАЙОНОВ
-- ============================================
CREATE TABLE district_types (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    code VARCHAR(20) UNIQUE NOT NULL,
    name_ru VARCHAR(50) NOT NULL,
    name_en VARCHAR(50) NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE district_types IS 'Типы административных районов и округов';

-- ============================================
-- ТИПЫ НАСЕЛЁННЫХ ПУНКТОВ
-- ============================================
CREATE TABLE locality_types (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    code VARCHAR(20) UNIQUE NOT NULL,
    name_ru VARCHAR(50) NOT NULL,
    name_en VARCHAR(50) NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE locality_types IS 'Типы населенных пунктов';

-- ============================================
-- СТРАНЫ
-- ============================================
CREATE TABLE countries (
    id SERIAL PRIMARY KEY,
    name_ru VARCHAR(100) NOT NULL,
    name_en VARCHAR(100) NOT NULL,
    population INTEGER,
    subregion VARCHAR(100),
    region VARCHAR(100),
    capital VARCHAR(100),
    currency_id SMALLINT REFERENCES currency(id),
    phone_code VARCHAR(10),
    internet_tld VARCHAR(10),
    centroid GEOGRAPHY(POINT, 4326),
    bbox GEOGRAPHY(POLYGON, 4326),
    flag_emoji VARCHAR(10),
    flag_image_url VARCHAR(500),
    is_active BOOLEAN DEFAULT TRUE,
    is_independent BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_population CHECK (population >= 0)
);

COMMENT ON TABLE countries IS 'Справочник стран мира';
COMMENT ON COLUMN countries.centroid IS 'Географический центр страны';

-- ============================================
-- РЕГИОНЫ
-- ============================================
CREATE TABLE regions (
    id SERIAL PRIMARY KEY,
    country_id INTEGER NOT NULL REFERENCES countries(id) ON DELETE CASCADE,
    name_ru VARCHAR(100) NOT NULL,
    name_en VARCHAR(100) NOT NULL,
    region_type_id SMALLINT REFERENCES region_types(id),
    population INTEGER,
    capital VARCHAR(100),
    timezone VARCHAR(50),
    centroid GEOGRAPHY(POINT, 4326),
    bbox GEOGRAPHY(POLYGON, 4326),
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_region_population CHECK (population >= 0),
    UNIQUE(country_id, name_ru)
);

COMMENT ON TABLE regions IS 'Регионы первого уровня (области, штаты, провинции)';

-- ============================================
-- РАЙОНЫ
-- ============================================
CREATE TABLE districts (
    id SERIAL PRIMARY KEY,
    region_id INTEGER NOT NULL REFERENCES regions(id) ON DELETE CASCADE,
    name_ru VARCHAR(100) NOT NULL,
    name_en VARCHAR(100) NOT NULL,
    district_type_id SMALLINT REFERENCES district_types(id),
    population INTEGER,
    admin_center VARCHAR(100),
    centroid GEOGRAPHY(POINT, 4326),
    bbox GEOGRAPHY(POLYGON, 4326),
    geom GEOGRAPHY(MULTIPOLYGON, 4326),
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_district_population CHECK (population >= 0),
    UNIQUE(region_id, name_ru)
);

COMMENT ON TABLE districts IS 'Районы и округа внутри регионов';

-- ============================================
-- НАСЕЛЁННЫЕ ПУНКТЫ
-- ============================================
CREATE TABLE localities (
    id SERIAL PRIMARY KEY,
    region_id INTEGER NOT NULL REFERENCES regions(id) ON DELETE CASCADE,
    district_id INTEGER REFERENCES districts(id) ON DELETE CASCADE,
    name_ru VARCHAR(100) NOT NULL,
    name_en VARCHAR(100) NOT NULL,
    historical_names TEXT[],
    locality_type_id SMALLINT NOT NULL REFERENCES locality_types(id),
    population INTEGER NOT NULL,
    is_capital BOOLEAN DEFAULT FALSE,
    is_region_capital BOOLEAN DEFAULT FALSE,
    is_district_capital BOOLEAN DEFAULT FALSE,
    main_postcode VARCHAR(20),
    postcode_range VARCHAR(100),
    timezone VARCHAR(50),
    centroid GEOGRAPHY(POINT, 4326) NOT NULL,
    bbox GEOGRAPHY(POLYGON, 4326),
    geom GEOGRAPHY(MULTIPOLYGON, 4326),
    is_active BOOLEAN DEFAULT TRUE,
    description TEXT,
    website VARCHAR(200),
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_locality_population CHECK (population >= 0),
    UNIQUE(region_id, name_ru, locality_type_id)
);

COMMENT ON TABLE localities IS 'Населенные пункты (города, поселки, села)';
COMMENT ON COLUMN localities.historical_names IS 'Исторические названия';

-- ============================================
-- УРОВНИ ДОСТУПА
-- ============================================
CREATE TABLE actor_access_levels (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    level VARCHAR(20) UNIQUE NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE actor_access_levels IS 'Уровни доступа пользователей';

-- ============================================
-- ТИПЫ СУЩНОСТЕЙ (для универсальных связей)
-- ============================================
DROP TABLE IF EXISTS entity_types CASCADE;
CREATE TABLE entity_types (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    code VARCHAR(30) UNIQUE NOT NULL,
    table_name VARCHAR(50) NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE entity_types IS 'Типы сущностей для универсальной системы связей';
COMMENT ON COLUMN entity_types.code IS 'actor, project, event, club, venue, resource, idea, comment и т.д.';