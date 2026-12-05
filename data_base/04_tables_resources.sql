-- ============================================
-- ФАЙЛ: 04_tables_resources.sql
-- НАЗНАЧЕНИЕ: Ресурсы (материальные, финансовые, локации, услуги)
-- ============================================

-- ============================================
-- ТИПЫ ЛОКАЦИЙ
-- ============================================
CREATE TABLE venue_types (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    type VARCHAR(50) NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE venue_types IS 'Типы локаций (stage, cafe, office, hall и т.д.)';

-- ============================================
-- ЛОКАЦИИ (МЕСТА ПРОВЕДЕНИЯ)
-- ============================================
CREATE TABLE venues (
    id SERIAL PRIMARY KEY,
    venue_uuid UUID DEFAULT gen_random_uuid() UNIQUE,
    
    title VARCHAR(100) NOT NULL,
    full_title VARCHAR(200),
    description TEXT,
    
    venue_type_id SMALLINT NOT NULL REFERENCES venue_types(id),
    locality_id INTEGER NOT NULL REFERENCES localities(id),
    
    -- Геоданные
    geom GEOGRAPHY(POINT, 4326),
    -- h3_index h3index GENERATED ALWAYS AS (h3_geo_to_h3(geom::geometry, 9)) STORED,
    address TEXT,
    
    -- Характеристики
    capacity INTEGER,
    area_sqm NUMERIC,
    
    -- Поиск
    keywords TEXT[] DEFAULT '{}',
    
    -- Вложения
    attachment VARCHAR(255),
    
    -- Мягкое удаление
    deleted_at TIMESTAMPTZ,
    
    -- Аудит
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by INTEGER REFERENCES actors(id),
    updated_by INTEGER REFERENCES actors(id)
);

COMMENT ON TABLE venues IS 'Локации (места проведения)';

-- ============================================
-- ТИПЫ МАТЕРИАЛЬНЫХ РЕСУРСОВ
-- ============================================
CREATE TABLE matresource_types (
    id SERIAL PRIMARY KEY,
    category VARCHAR(50) NOT NULL,
    sub_category VARCHAR(50),
    type VARCHAR(50),
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- МАТЕРИАЛЬНЫЕ РЕСУРСЫ
-- ============================================
CREATE TABLE matresources (
    id SERIAL PRIMARY KEY,
    resource_uuid UUID DEFAULT gen_random_uuid() UNIQUE,
    
    title VARCHAR(100) NOT NULL,
    description TEXT,
    
    matresource_type_id INTEGER NOT NULL REFERENCES matresource_types(id),
    
    -- Текущий статус
    status VARCHAR(20) DEFAULT 'available' CHECK (status IN ('available', 'in_use', 'maintenance', 'retired')),
    
    -- Количество
    quantity DECIMAL DEFAULT 1,
    unit VARCHAR(50),
    
    -- Геоданные
    locality_id INTEGER REFERENCES localities(id),
    geom GEOGRAPHY(POINT, 4326),
    -- h3_index h3index GENERATED ALWAYS AS (h3_geo_to_h3(geom::geometry, 9)) STORED,
    
    -- Поиск
    keywords TEXT[] DEFAULT '{}',
    
    -- Вложения
    attachment VARCHAR(255),
    
    -- Мягкое удаление
    deleted_at TIMESTAMPTZ,
    
    -- Аудит
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by INTEGER REFERENCES actors(id),
    updated_by INTEGER REFERENCES actors(id)
);

COMMENT ON TABLE matresources IS 'Материальные ресурсы';

-- ============================================
-- ТИПЫ ФИНАНСОВЫХ РЕСУРСОВ
-- ============================================
CREATE TABLE finresource_types (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    type VARCHAR(50) NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE finresource_types IS 'Типы финансовых ресурсов: donations, sponsorship, grant и т.д.';

-- ============================================
-- ИСТОЧНИКИ ФИНАНСИРОВАНИЯ
-- ============================================
CREATE TABLE funding_sources (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    code VARCHAR(30) UNIQUE NOT NULL,
    name_ru VARCHAR(100) NOT NULL,
    name_en VARCHAR(100) NOT NULL,
    description TEXT,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE funding_sources IS 'Источники финансирования (федеральные, региональные, частные и т.д.)';

-- ============================================
-- ФИНАНСОВЫЕ РЕСУРСЫ (с геоданными)
-- ============================================
CREATE TABLE finresources (
    id SERIAL PRIMARY KEY,
    resource_uuid UUID DEFAULT gen_random_uuid() UNIQUE,
    
    title VARCHAR(100) NOT NULL,
    description TEXT,
    
    finresource_type_id SMALLINT NOT NULL REFERENCES finresource_types(id),
    funding_source_id SMALLINT NOT NULL REFERENCES funding_sources(id),
    
    amount positive_decimal,
    currency_id SMALLINT REFERENCES currency(id),
    
    -- Геоданные
    locality_id INTEGER REFERENCES localities(id),
    geom GEOGRAPHY(POINT, 4326),
    -- h3_index h3index GENERATED ALWAYS AS (h3_geo_to_h3(geom::geometry, 9)) STORED,
    
    -- Доступность
    availability_start_date DATE,
    availability_end_date DATE,
    is_recurring BOOLEAN DEFAULT FALSE,
    recurring_period VARCHAR(20) CHECK (recurring_period IN ('monthly', 'quarterly', 'yearly')),
    
    -- Условия
    conditions TEXT,
    
    -- Поиск
    keywords TEXT[] DEFAULT '{}',
    
    -- Мягкое удаление
    deleted_at TIMESTAMPTZ,
    
    -- Аудит
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by INTEGER REFERENCES actors(id),
    updated_by INTEGER REFERENCES actors(id),
    
    CONSTRAINT chk_finresource_currency CHECK (
        (amount IS NULL AND currency_id IS NULL) OR
        (amount IS NOT NULL AND currency_id IS NOT NULL)
    ),
    CONSTRAINT chk_finresource_dates CHECK (
        (availability_end_date IS NULL) OR (availability_start_date <= availability_end_date)
    )
);

COMMENT ON TABLE finresources IS 'Финансовые ресурсы';
COMMENT ON COLUMN finresources.locality_id IS 'Населенный пункт, к которому привязан ресурс';
COMMENT ON COLUMN finresources.geom IS 'Географические координаты ресурса';

-- ============================================
-- УСЛУГИ
-- ============================================
CREATE TABLE services (
    id SERIAL PRIMARY KEY,
    service_uuid UUID DEFAULT gen_random_uuid() UNIQUE,
    
    title VARCHAR(100) NOT NULL,
    description TEXT,
    
    commercial_type_id SMALLINT NOT NULL REFERENCES commercial_types(id),
    
    -- Геоданные
    locality_id INTEGER REFERENCES localities(id),
    geom GEOGRAPHY(POINT, 4326),
    -- h3_index h3index GENERATED ALWAYS AS (h3_geo_to_h3(geom::geometry, 9)) STORED,
    
    -- Поиск
    keywords TEXT[] DEFAULT '{}',
    
    -- Вложения
    attachment VARCHAR(255),
    
    -- Мягкое удаление
    deleted_at TIMESTAMPTZ,
    
    -- Аудит
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by INTEGER REFERENCES actors(id),
    updated_by INTEGER REFERENCES actors(id)
);

COMMENT ON TABLE services IS 'Услуги';

-- ============================================
-- ИДЕИ
-- ============================================
CREATE TABLE ideas (
    id SERIAL PRIMARY KEY,
    idea_uuid UUID DEFAULT gen_random_uuid() UNIQUE,
    
    title VARCHAR(150),
    open_part TEXT,
    closed_part TEXT,
    detail_description TEXT,
    
    author_id INTEGER NOT NULL REFERENCES actors(id) ON DELETE CASCADE,
    
    commercial_type_id SMALLINT REFERENCES commercial_types(id) DEFAULT 2,
    public_type_id SMALLINT NOT NULL REFERENCES public_types(id) DEFAULT 1,
    
    keywords TEXT[] DEFAULT '{}',
    
    -- Мягкое удаление
    deleted_at TIMESTAMPTZ,
    
    -- Аудит
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by INTEGER REFERENCES actors(id),
    updated_by INTEGER REFERENCES actors(id)
);

COMMENT ON TABLE ideas IS 'Идеи';

-- ============================================
-- ТЕМЫ
-- ============================================
CREATE TABLE topics (
    id SERIAL PRIMARY KEY,
    topic_uuid UUID DEFAULT gen_random_uuid() UNIQUE,
    
    title VARCHAR(100) NOT NULL,
    description TEXT,
    
    public_type_id SMALLINT NOT NULL REFERENCES public_types(id) DEFAULT 1,
    author_id INTEGER NOT NULL REFERENCES actors(id),
    
    keywords TEXT[] DEFAULT '{}',
    
    -- Мягкое удаление
    deleted_at TIMESTAMPTZ,
    
    -- Аудит
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by INTEGER REFERENCES actors(id),
    updated_by INTEGER REFERENCES actors(id)
);

COMMENT ON TABLE topics IS 'Темы для обсуждения';

-- ============================================
-- ВЛАДЕЛЬЦЫ РЕСУРСОВ (СВЯЗИ)
-- ============================================
-- Используем универсальную систему связей для владения
-- link_type_id = (SELECT id FROM link_types WHERE code = 'ownership')