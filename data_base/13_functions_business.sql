-- ============================================
-- ФАЙЛ: 13_functions_business.sql
-- НАЗНАЧЕНИЕ: Бизнес-логика (потребности, запросы)
-- ============================================

-- ============================================
-- СОЗДАНИЕ ЗАПРОСА ИЗ ПОТРЕБНОСТИ
-- ============================================
CREATE OR REPLACE FUNCTION create_request_from_need(
    p_need_id BIGINT,
    p_created_by INTEGER
)
RETURNS UUID AS $$
DECLARE
    v_need RECORD;
    v_request_uuid UUID;
    v_request_type_id SMALLINT;
BEGIN
    -- Получаем данные потребности
    SELECT n.*, 
           p.author_id as project_author,
           e.author_id as event_author
    INTO v_need
    FROM needs n
    LEFT JOIN projects p ON n.owner_category_id = (SELECT id FROM need_owner_categories WHERE code = 'project') 
                         AND n.owner_id = p.id
    LEFT JOIN events e ON n.owner_category_id = (SELECT id FROM need_owner_categories WHERE code = 'event') 
                       AND n.owner_id = e.id
    WHERE n.id = p_need_id AND n.deleted_at IS NULL;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Потребность с ID % не найдена', p_need_id;
    END IF;
    
    -- Проверяем, нет ли уже активного запроса
    IF EXISTS (
        SELECT 1 FROM requests 
        WHERE metadata->>'need_id' = p_need_id::TEXT 
          AND request_status_id = (SELECT id FROM request_statuses WHERE status = 'active')
    ) THEN
        RAISE EXCEPTION 'Для этой потребности уже существует активный запрос';
    END IF;
    
    -- Определяем тип запроса
    SELECT id INTO v_request_type_id
    FROM request_types
    WHERE type = (
        SELECT code FROM need_types WHERE id = v_need.need_type_id
    );
    
    -- Создаём запрос
    INSERT INTO requests (
        requester_id,
        request_type_id,
        request_status_id,
        project_id,
        event_id,
        need_id,
        desired_start_date,
        desired_end_date,
        urgency_level,
        metadata
    ) VALUES (
        COALESCE(v_need.project_author, v_need.event_author, v_need.created_by),
        v_request_type_id,
        (SELECT id FROM request_statuses WHERE status = 'active'),
        CASE WHEN v_need.owner_category_id = (SELECT id FROM need_owner_categories WHERE code = 'project') 
             THEN v_need.owner_id ELSE NULL END,
        CASE WHEN v_need.owner_category_id = (SELECT id FROM need_owner_categories WHERE code = 'event') 
             THEN v_need.owner_id ELSE NULL END,
        p_need_id,
        v_need.start_date,
        v_need.end_date,
        CASE WHEN v_need.is_critical THEN 'urgent' ELSE 'normal' END,
        jsonb_build_object(
            'need_id', v_need.id,
            'need_type', (SELECT code FROM need_types WHERE id = v_need.need_type_id),
            'need_quantity', v_need.quantity,
            'need_amount', v_need.amount,
            'need_currency', v_need.currency_id
        )
    ) RETURNING request_uuid INTO v_request_uuid;
    
    -- Отправляем задачу в очередь для уведомлений
    PERFORM enqueue_job(
        'send_notification',
        jsonb_build_object(
            'type', 'request_created',
            'request_uuid', v_request_uuid,
            'need_id', p_need_id
        )
    );
    
    RETURN v_request_uuid;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION create_request_from_need IS 'Создаёт запрос из потребности';

-- ============================================
-- МАССОВОЕ СОЗДАНИЕ ЗАПРОСОВ ДЛЯ ВСЕХ НОВЫХ ПОТРЕБНОСТЕЙ
-- ============================================
CREATE OR REPLACE FUNCTION create_requests_for_new_needs(
    p_owner_category_code VARCHAR(30),
    p_owner_id BIGINT,
    p_created_by INTEGER
)
RETURNS INTEGER AS $$
DECLARE
    v_need_cursor CURSOR FOR
        SELECT id FROM needs
        WHERE owner_category_id = (SELECT id FROM need_owner_categories WHERE code = p_owner_category_code)
          AND owner_id = p_owner_id
          AND status = 'active'
          AND deleted_at IS NULL
          AND NOT EXISTS (
              SELECT 1 FROM requests 
              WHERE metadata->>'need_id' = needs.id::TEXT
                AND request_status_id = (SELECT id FROM request_statuses WHERE status = 'active')
          );
    v_need_id BIGINT;
    v_count INTEGER := 0;
    v_request_uuid UUID;
BEGIN
    OPEN v_need_cursor;
    
    LOOP
        FETCH v_need_cursor INTO v_need_id;
        EXIT WHEN NOT FOUND;
        
        SELECT create_request_from_need(v_need_id, p_created_by) INTO v_request_uuid;
        v_count := v_count + 1;
    END LOOP;
    
    CLOSE v_need_cursor;
    
    RETURN v_count;
END;
$$ LANGUAGE plpgsql;

COMMENT ON FUNCTION create_requests_for_new_needs IS 'Создаёт запросы для всех новых потребностей проекта/события';

-- ============================================
-- ОТМЕНА ПОТРЕБНОСТИ
-- ============================================
CREATE OR REPLACE FUNCTION cancel_need(
    p_need_id BIGINT,
    p_cancelled_by INTEGER
)
RETURNS BOOLEAN AS $$
BEGIN
    -- Отменяем связанные активные запросы (асинхронно)
    PERFORM enqueue_job(
        'process_donation', -- используем как generic job
        jsonb_build_object(
            'action', 'cancel_requests',
            'need_id', p_need_id,
            'cancelled_by', p_cancelled_by
        )
    );
    
    -- Отменяем саму потребность
    UPDATE needs
    SET status = 'cancelled',
        updated_at = CURRENT_TIMESTAMP,
        updated_by = p_cancelled_by
    WHERE id = p_need_id AND deleted_at IS NULL;
    
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- ПРОВЕРКА КРИТИЧЕСКИХ ПОТРЕБНОСТЕЙ
-- ============================================
CREATE OR REPLACE FUNCTION check_critical_needs(
    p_owner_category_code VARCHAR(30),
    p_owner_id BIGINT
)
RETURNS TABLE (
    need_id BIGINT,
    need_type VARCHAR(30),
    description TEXT,
    created_at TIMESTAMPTZ
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        n.id,
        nt.code,
        n.description,
        n.created_at
    FROM needs n
    JOIN need_types nt ON n.need_type_id = nt.id
    WHERE n.owner_category_id = (SELECT id FROM need_owner_categories WHERE code = p_owner_category_code)
      AND n.owner_id = p_owner_id
      AND n.is_critical = TRUE
      AND n.status != 'fulfilled'
      AND n.deleted_at IS NULL
    ORDER BY n.priority, n.created_at;
END;
$$ LANGUAGE plpgsql STABLE;

COMMENT ON FUNCTION check_critical_needs IS 'Возвращает все критические невыполненные потребности';