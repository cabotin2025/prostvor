-- ============================================
-- ФАЙЛ: 09_tables_queue.sql
-- НАЗНАЧЕНИЕ: Асинхронная очередь задач
-- ============================================

-- ============================================
-- ОЧЕРЕДЬ ЗАДАЧ
-- ============================================
CREATE TABLE async_jobs (
    id BIGSERIAL PRIMARY KEY,
    job_uuid UUID DEFAULT gen_random_uuid() UNIQUE,
    
    -- Тип задачи
    job_type job_type_enum NOT NULL,
    priority SMALLINT DEFAULT 5 CHECK (priority BETWEEN 1 AND 10),
    
    -- Данные
    payload JSONB NOT NULL,
    
    -- Состояние
    status VARCHAR(20) DEFAULT 'pending' CHECK (status IN (
        'pending', 'processing', 'completed', 'failed', 'retry'
    )),
    attempts SMALLINT DEFAULT 0,
    max_attempts SMALLINT DEFAULT 3,
    error_message TEXT,
    
    -- Планирование
    scheduled_for TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    
    -- Результат
    result JSONB,
    
    -- Аудит
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    created_by INTEGER REFERENCES actors(id),
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE async_jobs IS 'Очередь асинхронных задач';

-- Индексы для быстрого поиска задач
CREATE INDEX idx_async_jobs_pending ON async_jobs(status, scheduled_for, priority)
    WHERE status = 'pending';
CREATE INDEX idx_async_jobs_type ON async_jobs(job_type, status);

-- ============================================
-- ИСТОРИЯ ВЫПОЛНЕНИЯ ЗАДАЧ
-- ============================================
CREATE TABLE job_history (
    id BIGSERIAL PRIMARY KEY,
    job_uuid UUID NOT NULL,
    job_type job_type_enum NOT NULL,
    status VARCHAR(20) NOT NULL,
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    duration_ms INTEGER,
    error_message TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE job_history IS 'История выполнения задач';