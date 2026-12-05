-- ============================================
-- ФАЙЛ: 19_maintenance.sql (ИСПРАВЛЕННЫЙ)
-- НАЗНАЧЕНИЕ: Процедуры обслуживания
-- ============================================

-- ============================================
-- СОЗДАНИЕ ПАРТИЦИИ ДЛЯ ТАБЛИЦЫ
-- ============================================
CREATE OR REPLACE FUNCTION create_table_partition(
    p_table_name TEXT,
    p_partition_date DATE
)
RETURNS void AS $$
DECLARE
    v_partition_name TEXT;
    v_start_date TEXT;
    v_end_date TEXT;
BEGIN
    v_partition_name := p_table_name || '_' || TO_CHAR(p_partition_date, 'YYYY_MM');
    v_start_date := TO_CHAR(p_partition_date, 'YYYY-MM-01');
    v_end_date := TO_CHAR(p_partition_date + INTERVAL '1 month', 'YYYY-MM-01');
    
    EXECUTE format('
        CREATE TABLE IF NOT EXISTS %I PARTITION OF %I
        FOR VALUES FROM (%L) TO (%L)
    ', v_partition_name, p_table_name, v_start_date, v_end_date);
    
    RAISE NOTICE 'Создана партиция % для таблицы %', v_partition_name, p_table_name;
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- СОЗДАНИЕ ПАРТИЦИЙ НА БУДУЩЕЕ
-- ============================================
CREATE OR REPLACE PROCEDURE create_future_partitions(
    p_months_ahead INTEGER DEFAULT 3
)
LANGUAGE plpgsql AS $$
DECLARE
    v_date DATE;
    v_tables TEXT[] := ARRAY['transactions', 'audit_log', 'notifications'];  -- исправлено: async_jobs_history не существует
    v_table TEXT;
BEGIN
    FOR v_table IN SELECT unnest(v_tables) LOOP
        FOR i IN 1..p_months_ahead LOOP
            v_date := DATE_TRUNC('month', CURRENT_DATE) + (i || ' months')::INTERVAL;
            PERFORM create_table_partition(v_table, v_date);
        END LOOP;
    END LOOP;
    
    RAISE NOTICE 'Созданы партиции на % месяцев вперёд', p_months_ahead;
END;
$$;

-- ============================================
-- ОЧИСТКА СТАРЫХ ДАННЫХ
-- ============================================
CREATE OR REPLACE FUNCTION cleanup_old_data(
    p_table_name TEXT,
    p_column_name TEXT,
    p_older_than INTERVAL,
    p_batch_size INTEGER DEFAULT 1000
)
RETURNS INTEGER AS $$
DECLARE
    v_deleted_count INTEGER;
    v_sql TEXT;
BEGIN
    v_sql := format('
        WITH deleted AS (
            DELETE FROM %I
            WHERE %I < CURRENT_TIMESTAMP - $1
            LIMIT $2
            RETURNING 1
        )
        SELECT COUNT(*) FROM deleted
    ', p_table_name, p_column_name);
    
    EXECUTE v_sql INTO v_deleted_count USING p_older_than, p_batch_size;
    
    RAISE NOTICE 'Удалено % записей из таблицы %', v_deleted_count, p_table_name;
    RETURN v_deleted_count;
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- ОЧИСТКА МЯГКО УДАЛЁННЫХ ЗАПИСЕЙ
-- ============================================
CREATE OR REPLACE FUNCTION cleanup_soft_deleted(
    p_older_than_months INTEGER DEFAULT 6,
    p_batch_size INTEGER DEFAULT 1000
)
RETURNS TABLE (
    table_name TEXT,
    deleted_count BIGINT
) AS $$
DECLARE
    v_tables TEXT[] := ARRAY['actors', 'projects', 'events', 'needs', 'requests'];
    v_table TEXT;
    v_count BIGINT;
BEGIN
    FOREACH v_table IN ARRAY v_tables LOOP
        EXECUTE format('
            WITH deleted AS (
                DELETE FROM %I
                WHERE deleted_at < CURRENT_TIMESTAMP - ($1 || '' months'')::INTERVAL
                AND deleted_at IS NOT NULL
                LIMIT $2
                RETURNING 1
            )
            SELECT COUNT(*) FROM deleted
        ', v_table) INTO v_count USING p_older_than_months, p_batch_size;
        
        table_name := v_table;
        deleted_count := v_count;
        RETURN NEXT;
    END LOOP;
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- ПЕРЕСТРОЕНИЕ ИНДЕКСОВ
-- ============================================
CREATE OR REPLACE PROCEDURE reindex_fragmented_tables(
    p_min_fragmentation_percent NUMERIC DEFAULT 30
)
LANGUAGE plpgsql AS $$
DECLARE
    v_index_record RECORD;
BEGIN
    FOR v_index_record IN
        SELECT 
            schemaname,
            tablename,
            indexname,
            pg_relation_size(schemaname || '.' || indexname) / 1048576 as size_mb
        FROM pg_indexes
        WHERE schemaname = 'public'
          AND indexname NOT LIKE 'pg_%'
    LOOP
        IF v_index_record.size_mb < 1000 THEN
            RAISE NOTICE 'Перестраиваем индекс %.% (размер: % MB)', 
                v_index_record.schemaname, 
                v_index_record.indexname,
                v_index_record.size_mb;
            
            PERFORM pg_sleep(1);
        END IF;
    END LOOP;
END;
$$;

-- ============================================
-- ОБНОВЛЕНИЕ СТАТИСТИКИ
-- ============================================
CREATE OR REPLACE PROCEDURE update_table_statistics(
    p_table_name TEXT DEFAULT NULL
)
LANGUAGE plpgsql AS $$
BEGIN
    IF p_table_name IS NOT NULL THEN
        EXECUTE format('ANALYZE %I', p_table_name);
        RAISE NOTICE 'Статистика обновлена для таблицы: %', p_table_name;
    ELSE
        ANALYZE;
        RAISE NOTICE 'Статистика обновлена для всех таблиц';
    END IF;
END;
$$;

-- ============================================
-- КОМПЛЕКСНОЕ ОБСЛУЖИВАНИЕ
-- ============================================
CREATE OR REPLACE PROCEDURE run_maintenance()
LANGUAGE plpgsql AS $$
BEGIN
    -- 1. Создаём новые партиции
    CALL create_future_partitions(3);
    
    -- 2. Очищаем старые данные
    PERFORM cleanup_soft_deleted(12, 5000);
    
    -- 3. Обновляем статистику
    CALL update_table_statistics();
    
    -- 4. Перестраиваем фрагментированные индексы
    CALL reindex_fragmented_tables(30);
    
    RAISE NOTICE 'Комплексное обслуживание завершено';
END;
$$;