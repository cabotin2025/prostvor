-- ============================================
-- ФАЙЛ: 10_tables_calendar.sql
-- НАЗНАЧЕНИЕ: Календарь и планирование
-- ============================================

-- ============================================
-- КАЛЕНДАРНЫЕ ЗАПИСИ
-- ============================================
CREATE TABLE calendar_entries (
    id BIGSERIAL PRIMARY KEY,
    entry_uuid UUID DEFAULT gen_random_uuid() UNIQUE,
    
    -- Владелец (через entity_links)
    owner_link_id BIGINT REFERENCES entity_links(id) ON DELETE CASCADE,
    
    -- Содержание
    title VARCHAR(200) NOT NULL,
    description TEXT,
    
    -- Дата и время
    entry_date DATE NOT NULL,
    start_time TIME,
    end_time TIME,
    is_all_day BOOLEAN DEFAULT FALSE,
    
    -- Публичность
    public_type_id SMALLINT NOT NULL REFERENCES public_types(id) DEFAULT 2,
    
    -- Дополнительно
    location VARCHAR(255),
    color VARCHAR(7) DEFAULT '#607D8B',
    
    -- Мягкое удаление
    deleted_at TIMESTAMPTZ,
    
    -- Аудит
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by_actor_id INTEGER NOT NULL REFERENCES actors(id),
    
    CONSTRAINT chk_calendar_times CHECK (
        (end_time IS NULL OR start_time <= end_time) OR is_all_day
    ),
    CONSTRAINT chk_calendar_all_day CHECK (
        NOT (is_all_day = TRUE AND (start_time IS NOT NULL OR end_time IS NOT NULL))
    )
);

COMMENT ON TABLE calendar_entries IS 'Произвольные календарные записи';

CREATE INDEX idx_calendar_entries_owner ON calendar_entries(owner_link_id);
CREATE INDEX idx_calendar_entries_date ON calendar_entries(entry_date);