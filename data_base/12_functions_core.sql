-- ============================================
-- ФАЙЛ: 12_functions_core.sql (ИСПРАВЛЕННЫЙ)
-- НАЗНАЧЕНИЕ: Базовые функции
-- ============================================

-- ============================================
-- ПОЛУЧЕНИЕ ID СИСТЕМНОГО АКТОРА
-- ============================================
CREATE OR REPLACE FUNCTION get_system_actor_id()
RETURNS INTEGER AS $$
DECLARE
    v_system_id INTEGER;
BEGIN
    SELECT id INTO v_system_id FROM actors WHERE nickname = 'system' LIMIT 1;
    
    IF v_system_id IS NULL THEN
        RAISE EXCEPTION 'Системный пользователь с nickname "system" не найден';
    END IF;
    
    RETURN v_system_id;
END;
$$ LANGUAGE plpgsql STABLE;

COMMENT ON FUNCTION get_system_actor_id IS 'Возвращает ID системного пользователя';

-- ============================================
-- ОБНОВЛЕНИЕ TIMESTAMP
-- ============================================
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION update_updated_at_column IS 'Универсальная функция для триггера обновления updated_at';

-- ============================================
-- УСТАНОВКА ПОЛЕЙ АУДИТА
-- ============================================
CREATE OR REPLACE FUNCTION set_audit_fields()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        NEW.created_by := COALESCE(NEW.created_by, get_system_actor_id());
        NEW.updated_by := COALESCE(NEW.updated_by, get_system_actor_id());
    ELSIF TG_OP = 'UPDATE' THEN
        NEW.updated_by := COALESCE(NEW.updated_by, get_system_actor_id());
        NEW.updated_at := CURRENT_TIMESTAMP;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION set_audit_fields IS 'Универсальная функция для заполнения полей аудита';

-- ============================================
-- ГЕНЕРАЦИЯ НОМЕРА СЧЕТА
-- ============================================
CREATE OR REPLACE FUNCTION generate_account_number(
    p_account_type_code VARCHAR(4)
)
RETURNS VARCHAR(20) AS $$
DECLARE
    v_pattern VARCHAR(50);
    v_sequence INTEGER;
    v_number VARCHAR(20);
    v_year_month VARCHAR(6);
BEGIN
    SELECT pattern, current_sequence 
    INTO v_pattern, v_sequence
    FROM account_number_patterns anp
    JOIN account_types at ON anp.account_type_id = at.id
    WHERE at.code = p_account_type_code
    FOR UPDATE;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Шаблон для типа счета % не найден', p_account_type_code;
    END IF;
    
    v_year_month := TO_CHAR(CURRENT_DATE, 'YYYYMM');
    v_number := REPLACE(v_pattern, '{YYYYMM}', v_year_month);
    v_number := REPLACE(v_number, '{SEQ:6}', LPAD((v_sequence + 1)::TEXT, 6, '0'));
    
    UPDATE account_number_patterns 
    SET current_sequence = current_sequence + 1
    WHERE account_type_id = (SELECT id FROM account_types WHERE code = p_account_type_code);
    
    RETURN v_number;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION generate_account_number IS 'Генерирует уникальный номер счета по шаблону';

-- ============================================
-- ДОБАВЛЕНИЕ ЗАДАЧИ В ОЧЕРЕДЬ
-- ============================================
CREATE OR REPLACE FUNCTION enqueue_job(
    p_job_type job_type_enum,
    p_payload JSONB,
    p_priority SMALLINT DEFAULT 5,
    p_scheduled_for TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    p_created_by INTEGER DEFAULT NULL
)
RETURNS UUID AS $$
DECLARE
    v_job_uuid UUID;
BEGIN
    INSERT INTO async_jobs (
        job_type,
        priority,
        payload,
        scheduled_for,
        created_by
    ) VALUES (
        p_job_type,
        p_priority,
        p_payload,
        p_scheduled_for,
        COALESCE(p_created_by, get_system_actor_id())
    ) RETURNING job_uuid INTO v_job_uuid;
    
    RETURN v_job_uuid;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION enqueue_job IS 'Добавляет задачу в асинхронную очередь';

-- ============================================
-- ПРОВЕРКА ПРАВ ДОСТУПА (ЦЕНТРАЛИЗОВАННАЯ)
-- ============================================
CREATE OR REPLACE FUNCTION check_entity_access(
    p_user_id INTEGER,
    p_entity_type_code VARCHAR(30),
    p_entity_id INTEGER,  -- Исправлено: было BIGINT, стало INTEGER
    p_required_level VARCHAR(20) DEFAULT 'read'
)
RETURNS BOOLEAN AS $$
DECLARE
    v_has_access BOOLEAN;
    v_entity_type_id SMALLINT;
BEGIN
    -- Получаем ID типа сущности
    SELECT id INTO v_entity_type_id 
    FROM entity_types 
    WHERE code = p_entity_type_code;
    
    IF v_entity_type_id IS NULL THEN
        RETURN FALSE;
    END IF;
    
    -- Проверяем доступ в зависимости от типа
    CASE p_entity_type_code
        WHEN 'actor' THEN
            SELECT 
                (p_entity_id = p_user_id) OR
                EXISTS (
                    SELECT 1 FROM actors a
                    JOIN actor_types at ON a.actor_type_id = at.id
                    WHERE a.id = p_entity_id
                      AND at.code IN ('organization', 'community')
                      AND a.deleted_at IS NULL
                ) INTO v_has_access;
                
        WHEN 'project' THEN
            SELECT EXISTS (
                SELECT 1 FROM projects p
                WHERE p.id = p_entity_id
                  AND p.deleted_at IS NULL
                  AND (
                      p.public_type_id = (SELECT id FROM public_types WHERE type = 'public')
                      OR p.author_id = p_user_id
                      OR p.director_id = p_user_id
                      OR p.project_tutor_id = p_user_id
                      OR p.project_admin_id = p_user_id
                      OR EXISTS (
                          SELECT 1 FROM actors_projects 
                          WHERE project_id = p.id AND actor_id = p_user_id
                      )
                  )
            ) INTO v_has_access;
            
        WHEN 'event' THEN
            SELECT EXISTS (
                SELECT 1 FROM events e
                WHERE e.id = p_entity_id
                  AND e.deleted_at IS NULL
                  AND (
                      e.public_type_id = (SELECT id FROM public_types WHERE type = 'public')
                      OR e.author_id = p_user_id
                      OR e.event_admin_id = p_user_id
                      OR EXISTS (
                          SELECT 1 FROM actors_events 
                          WHERE event_id = e.id AND actor_id = p_user_id
                      )
                  )
            ) INTO v_has_access;
            
        ELSE
            v_has_access := FALSE;
    END CASE;
    
    RETURN COALESCE(v_has_access, FALSE);
END;
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER;

COMMENT ON FUNCTION check_entity_access IS 'Централизованная функция проверки прав доступа к сущностям';