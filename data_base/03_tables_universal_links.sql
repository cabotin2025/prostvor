-- ============================================
-- ФАЙЛ: 03_tables_universal_links.sql
-- НАЗНАЧЕНИЕ: Универсальная система связей
-- ============================================

-- ============================================
-- ТИПЫ СВЯЗЕЙ (СПРАВОЧНИК)
-- ============================================
CREATE TABLE link_types (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    code VARCHAR(30) UNIQUE NOT NULL,
    name_ru VARCHAR(100) NOT NULL,
    name_en VARCHAR(100) NOT NULL,
    description TEXT,
    allows_metadata BOOLEAN DEFAULT TRUE,
    allows_content BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE link_types IS 'Типы связей между сущностями';

-- ============================================
-- УНИВЕРСАЛЬНЫЕ СВЯЗИ
-- ============================================
CREATE TABLE entity_links (
    id BIGINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    link_uuid UUID DEFAULT gen_random_uuid() UNIQUE,
    link_type_id SMALLINT NOT NULL REFERENCES link_types(id),
    source_entity_type_id SMALLINT NOT NULL REFERENCES entity_types(id),
    source_entity_id BIGINT NOT NULL,
    target_entity_type_id SMALLINT NOT NULL REFERENCES entity_types(id),
    target_entity_id BIGINT NOT NULL,
    metadata JSONB DEFAULT '{}',
    weight DECIMAL(10, 4),
    valid_from TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    valid_to TIMESTAMPTZ,
    deleted_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by INTEGER REFERENCES actors(id),
    updated_by INTEGER REFERENCES actors(id)
);

COMMENT ON TABLE entity_links IS 'Универсальные связи между любыми сущностями';

-- Уникальный индекс вместо UNIQUE ограничения
CREATE UNIQUE INDEX idx_entity_links_unique 
ON entity_links(link_type_id, source_entity_type_id, source_entity_id,
                target_entity_type_id, target_entity_id, 
                COALESCE(deleted_at, '1970-01-01'::TIMESTAMPTZ));

-- Индексы для быстрого поиска
CREATE INDEX idx_entity_links_source ON entity_links(link_type_id, source_entity_type_id, source_entity_id);
CREATE INDEX idx_entity_links_target ON entity_links(link_type_id, target_entity_type_id, target_entity_id);
CREATE INDEX idx_entity_links_metadata ON entity_links USING GIN (metadata);
CREATE INDEX idx_entity_links_valid ON entity_links(valid_from, valid_to) WHERE valid_to IS NOT NULL;

-- ============================================
-- КОНТЕНТ ДЛЯ СВЯЗЕЙ
-- ============================================
CREATE TABLE entity_content (
    id BIGINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    content_uuid UUID DEFAULT gen_random_uuid() UNIQUE,
    entity_link_id BIGINT REFERENCES entity_links(id) ON DELETE CASCADE,
    content_type VARCHAR(30) NOT NULL,
    content_text TEXT,
    content_json JSONB,
    content_blob BYTEA,
    metadata JSONB DEFAULT '{}';
    mime_type VARCHAR(100),
    file_name VARCHAR(255),
    file_size BIGINT,
    checksum VARCHAR(64),
    deleted_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by INTEGER REFERENCES actors(id),
    updated_by INTEGER REFERENCES actors(id)
);

COMMENT ON TABLE entity_content IS 'Контент для связей (заметки, файлы, сообщения)';

CREATE INDEX idx_entity_content_link ON entity_content(entity_link_id);
CREATE INDEX idx_entity_content_created ON entity_content(created_by, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_entity_content_metadata ON entity_content USING GIN (metadata);

-- ============================================
-- ИСТОРИЯ ИЗМЕНЕНИЙ СВЯЗЕЙ
-- ============================================
CREATE TABLE entity_links_history (
    id BIGINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    entity_link_id BIGINT NOT NULL REFERENCES entity_links(id) ON DELETE CASCADE,
    changed_by INTEGER REFERENCES actors(id),
    old_metadata JSONB,
    new_metadata JSONB,
    change_reason TEXT,
    changed_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE entity_links_history IS 'История изменений метаданных связей';