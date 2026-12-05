-- ============================================
-- ФАЙЛ: 18_permissions.sql (ИСПРАВЛЕННЫЙ)
-- НАЗНАЧЕНИЕ: Централизованная система прав
-- ============================================

-- ============================================
-- СОЗДАНИЕ РОЛЕЙ
-- ============================================
CREATE ROLE app_readonly WITH NOLOGIN;
CREATE ROLE app_user WITH NOLOGIN;
CREATE ROLE app_admin WITH NOLOGIN;
CREATE ROLE app_system WITH NOLOGIN;

COMMENT ON ROLE app_readonly IS 'Только чтение для аналитики и отчётов';
COMMENT ON ROLE app_user IS 'Обычный пользователь платформы';
COMMENT ON ROLE app_admin IS 'Администратор с полным доступом';
COMMENT ON ROLE app_system IS 'Системная роль для обслуживания';

-- ============================================
-- СОЗДАНИЕ ПОЛЬЗОВАТЕЛЯ ПРИЛОЖЕНИЯ
-- ============================================
DO $$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'creative_center_user') THEN
        CREATE USER creative_center_user WITH PASSWORD NULL IN ROLE app_user;
        RAISE NOTICE 'Пользователь creative_center_user создан. Пароль не установлен.';
    END IF;
END
$$;

-- ============================================
-- ПРАВА ДЛЯ РОЛИ ТОЛЬКО ЧТЕНИЯ
-- ============================================
GRANT CONNECT ON DATABASE creative_center_base TO app_readonly;
GRANT USAGE ON SCHEMA public TO app_readonly;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO app_readonly;
GRANT SELECT ON ALL SEQUENCES IN SCHEMA public TO app_readonly;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO app_readonly;

-- ============================================
-- ПРАВА ДЛЯ ОБЫЧНОГО ПОЛЬЗОВАТЕЛЯ
-- ============================================
GRANT app_readonly TO app_user;

-- CRUD на основные таблицы
GRANT INSERT, UPDATE ON 
    actors, actor_details, projects, events, sub_events,
    clubs, groups, needs, requests, offers, negotiations, contracts
TO app_user;

GRANT USAGE ON SEQUENCE 
    actors_id_seq, projects_id_seq, events_id_seq, needs_id_seq,
    requests_id_seq, offers_id_seq, negotiations_id_seq, contracts_id_seq
TO app_user;

-- Ограниченный доступ к финансовым таблицам (только через функции)
REVOKE ALL ON accounts, transactions, donations FROM app_user;
REVOKE ALL ON account_owners, transaction_items FROM app_user;

-- Доступ к просмотру своих данных
GRANT SELECT ON v_actor_account_balance TO app_user;
GRANT SELECT ON v_actor_transaction_history TO app_user;
GRANT SELECT ON v_actor_calendar TO app_user;

-- ============================================
-- ПРАВА ДЛЯ АДМИНИСТРАТОРА
-- ============================================
GRANT app_user TO app_admin;
GRANT ALL ON ALL TABLES IN SCHEMA public TO app_admin;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO app_admin;
GRANT ALL ON ALL FUNCTIONS IN SCHEMA public TO app_admin;

-- ============================================
-- ПРАВА ДЛЯ СИСТЕМНОЙ РОЛИ
-- ============================================
GRANT app_admin TO app_system;
GRANT CREATE ON DATABASE creative_center_base TO app_system;

-- ============================================
-- RLS (ROW LEVEL SECURITY)
-- ============================================

-- Включаем RLS для основных таблиц
ALTER TABLE actors ENABLE ROW LEVEL SECURITY;
ALTER TABLE projects ENABLE ROW LEVEL SECURITY;
ALTER TABLE events ENABLE ROW LEVEL SECURITY;
ALTER TABLE needs ENABLE ROW LEVEL SECURITY;
ALTER TABLE requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE offers ENABLE ROW LEVEL SECURITY;

-- Политика для акторов
CREATE POLICY actor_policy ON actors
    USING (
        id = current_setting('app.current_actor_id')::INTEGER
        OR actor_type_id IN (SELECT id FROM actor_types WHERE code IN ('organization', 'community'))
        OR EXISTS (
            SELECT 1 FROM account_owners ao
            JOIN accounts acc ON ao.account_id = acc.id
            WHERE ao.entity_type_id = (SELECT id FROM entity_types WHERE code = 'actor')
              AND ao.entity_id = actors.id
              AND EXISTS (
                  SELECT 1 FROM account_owners ao2
                  WHERE ao2.account_id = acc.id
                    AND ao2.entity_type_id = (SELECT id FROM entity_types WHERE code = 'actor')
                    AND ao2.entity_id = current_setting('app.current_actor_id')::INTEGER
              )
        )
    );

-- Политика для проектов
CREATE POLICY project_policy ON projects
    USING (check_entity_access(
        current_setting('app.current_actor_id')::INTEGER,
        'project',
        id
    ));

-- Политика для событий
CREATE POLICY event_policy ON events
    USING (check_entity_access(
        current_setting('app.current_actor_id')::INTEGER,
        'event',
        id
    ));

COMMENT ON POLICY actor_policy ON actors IS 'Политика доступа к данным участников';
COMMENT ON POLICY project_policy ON projects IS 'Политика доступа к проектам';