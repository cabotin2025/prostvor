-- ============================================
-- ФАЙЛ: 17_views.sql (ИСПРАВЛЕННАЯ ВЕРСИЯ)
-- НАЗНАЧЕНИЕ: Представления для отчётов
-- ============================================

-- ============================================
-- СВОДКА ПО АКТИВНЫМ ПРОЕКТАМ
-- ============================================
CREATE OR REPLACE VIEW v_active_projects_summary AS
SELECT 
    p.id,
    p.project_uuid,
    p.title,
    p.start_date,
    p.end_date,
    ps.status AS project_status,
    d.name AS direction,
    COUNT(DISTINCT ap.actor_id) AS participant_count,
    COUNT(CASE WHEN n.status = 'active' THEN 1 END) AS active_needs_count,
    COUNT(CASE WHEN n.is_critical AND n.status != 'fulfilled' THEN 1 END) AS critical_needs_count
FROM projects p
JOIN project_statuses ps ON p.project_status_id = ps.id
JOIN directions d ON p.direction_id = d.id
LEFT JOIN actors_projects ap ON p.id = ap.project_id AND ap.is_active = TRUE
LEFT JOIN needs n ON n.owner_category_id = (SELECT id FROM need_owner_categories WHERE code = 'project')
                 AND n.owner_id = p.id AND n.deleted_at IS NULL
WHERE p.deleted_at IS NULL
GROUP BY p.id, p.project_uuid, p.title, p.start_date, p.end_date, ps.status, d.name;

COMMENT ON VIEW v_active_projects_summary IS 'Сводка по активным проектам';

-- ============================================
-- ПОТРЕБНОСТИ, ГОТОВЫЕ К ЗАПРОСУ
-- ============================================
CREATE OR REPLACE VIEW v_needs_ready_for_request AS
SELECT 
    n.id AS need_id,
    n.need_uuid,
    nt.code AS need_type,
    noc.code AS owner_type,
    n.owner_id,
    CASE noc.code
        WHEN 'project' THEN (SELECT title FROM projects WHERE id = n.owner_id)
        WHEN 'event' THEN (SELECT title FROM events WHERE id = n.owner_id)
        WHEN 'sub_event' THEN (SELECT title FROM sub_events WHERE id = n.owner_id)
    END AS owner_title,
    n.quantity,
    n.unit,
    n.amount,
    c.code AS currency_code,
    n.description,
    n.is_critical,
    n.priority,
    n.created_at
FROM needs n
JOIN need_types nt ON n.need_type_id = nt.id
JOIN need_owner_categories noc ON n.owner_category_id = noc.id
LEFT JOIN currency c ON n.currency_id = c.id
WHERE n.status = 'active'
  AND n.deleted_at IS NULL
  AND NOT EXISTS (
      SELECT 1 FROM requests r
      WHERE r.metadata->>'need_id' = n.id::TEXT
        AND r.request_status_id = (SELECT id FROM request_statuses WHERE status = 'active')
  )
ORDER BY n.is_critical DESC, n.priority, n.created_at;

COMMENT ON VIEW v_needs_ready_for_request IS 'Потребности, готовые к созданию запроса';

-- ============================================
-- ДЕТАЛЬНАЯ ИНФОРМАЦИЯ О ПОТРЕБНОСТЯХ С ЗАПРОСАМИ
-- ============================================
CREATE OR REPLACE VIEW v_needs_with_requests AS
SELECT 
    n.id AS need_id,
    nt.code AS need_type,
    noc.code AS owner_type,
    n.owner_id,
    n.description AS need_description,
    n.quantity,
    n.amount,
    n.is_critical,
    n.status AS need_status,
    n.created_at AS need_created,
    r.id AS request_id,
    r.request_uuid,
    rs.status AS request_status,
    r.created_at AS request_created,
    cont.id AS contract_id,
    cont.fulfillment_status AS contract_status
FROM needs n
JOIN need_types nt ON n.need_type_id = nt.id
JOIN need_owner_categories noc ON n.owner_category_id = noc.id
LEFT JOIN requests r ON r.metadata->>'need_id' = n.id::TEXT
LEFT JOIN request_statuses rs ON r.request_status_id = rs.id
LEFT JOIN negotiations neg ON neg.request_id = r.id
LEFT JOIN contracts cont ON cont.negotiation_id = neg.id
WHERE n.deleted_at IS NULL
ORDER BY n.created_at DESC;

COMMENT ON VIEW v_needs_with_requests IS 'Потребности с привязкой к запросам и контрактам';

-- ============================================
-- БАЛАНСЫ СЧЕТОВ УЧАСТНИКОВ
-- ============================================
CREATE OR REPLACE VIEW v_actor_account_balance AS
SELECT 
    a.id as actor_id,
    a.nickname,
    acc.id as account_id,
    acc.number as account_number,
    acc.current_balance,
    c.code as currency_code,
    c.symbol as currency_symbol,
    acc.last_transaction_at
FROM actors a
JOIN account_owners ao ON ao.entity_type_id = (SELECT id FROM entity_types WHERE code = 'actor')
                      AND ao.entity_id = a.id
                      AND ao.deleted_at IS NULL
JOIN accounts acc ON ao.account_id = acc.id AND acc.status = 'active'
JOIN currency c ON acc.currency_id = c.id
WHERE a.deleted_at IS NULL;

COMMENT ON VIEW v_actor_account_balance IS 'Текущие балансы по счетам участников';

-- ============================================
-- ИСТОРИЯ ТРАНЗАКЦИЙ УЧАСТНИКА
-- ============================================
CREATE OR REPLACE VIEW v_actor_transaction_history AS
SELECT 
    t.transaction_uuid,
    t.transaction_type,
    t.status,
    t.amount,
    fc.code as from_currency,
    t.converted_amount,
    tc.code as to_currency,
    t.exchange_rate,
    t.fee_amount,
    t.description,
    t.effective_date,
    t.created_at,
    fa.number as from_account,
    ta.number as to_account
FROM transactions t
LEFT JOIN accounts fa ON t.from_account_id = fa.id
LEFT JOIN accounts ta ON t.to_account_id = ta.id
LEFT JOIN currency fc ON t.currency_id = fc.id
LEFT JOIN currency tc ON (SELECT currency_id FROM accounts WHERE id = t.to_account_id) = tc.id
WHERE t.status = 'completed'
ORDER BY t.created_at DESC;

-- ============================================
-- АКТИВНЫЕ ВЫБОРНЫЕ КАМПАНИИ
-- ============================================
CREATE OR REPLACE VIEW v_active_election_campaigns AS
SELECT 
    ec.campaign_uuid,
    ect.name_ru as campaign_type,
    ast.status as target_status,
    d.name as direction_name,
    c.name_ru as country_name,
    r.name_ru as region_name,
    l.name_ru as locality_name,
    ec.nomination_start_date,
    ec.nomination_end_date,
    ec.voting_start_date,
    ec.voting_end_date,
    ec.results_date,
    ecs.name_ru as status,
    (SELECT COUNT(*) FROM campaign_participants cp 
     WHERE cp.campaign_id = ec.id AND cp.role_id = (SELECT id FROM election_roles WHERE code = 'candidate')) as candidates_count,
    (SELECT COUNT(*) FROM campaign_participants cp 
     WHERE cp.campaign_id = ec.id AND cp.role_id = (SELECT id FROM election_roles WHERE code = 'voter')) as voters_count
FROM election_campaigns ec
JOIN election_campaign_types ect ON ec.campaign_type_id = ect.id
JOIN election_campaign_statuses ecs ON ec.status_id = ecs.id
LEFT JOIN actor_statuses ast ON ec.target_status_id = ast.id
LEFT JOIN directions d ON ec.direction_id = d.id
LEFT JOIN countries c ON ec.country_id = c.id
LEFT JOIN regions r ON ec.region_id = r.id
LEFT JOIN localities l ON ec.locality_id = l.id
WHERE ecs.code NOT IN ('completed', 'cancelled', 'archived')
ORDER BY ec.voting_start_date;

-- ============================================
-- КАЛЕНДАРЬ УЧАСТНИКА
-- ============================================
CREATE OR REPLACE VIEW v_actor_calendar AS
-- Подсобытия из проектов, где участник занят
SELECT 
    ap.actor_id,
    'sub_event' AS entry_type,
    'project' AS source_type,
    p.id AS source_id,
    p.title AS source_title,
    se.id AS sub_event_id,
    NULL::BIGINT AS calendar_entry_id,
    se.title,
    se.description,
    se.start_date AS entry_date,
    se.start_time,
    se.end_time,
    FALSE AS is_all_day,
    se.public_type_id,
    NULL::VARCHAR AS location,
    CASE 
        WHEN se.public_type_id = (SELECT id FROM public_types WHERE type = 'public') 
        THEN '#FF9800'
        ELSE '#FFB74D'
    END AS color,
    se.created_at
FROM actors_projects ap
JOIN sub_events se ON se.project_id = ap.project_id
JOIN projects p ON ap.project_id = p.id
WHERE ap.is_active = TRUE 
  AND se.deleted_at IS NULL
  AND p.deleted_at IS NULL
  AND se.start_date IS NOT NULL

UNION ALL

-- Подсобытия из событий
SELECT 
    ae.actor_id,
    'sub_event' AS entry_type,
    'event' AS source_type,
    e.id AS source_id,
    e.title AS source_title,
    se.id AS sub_event_id,
    NULL::BIGINT AS calendar_entry_id,
    se.title,
    se.description,
    se.start_date,
    se.start_time,
    se.end_time,
    FALSE AS is_all_day,
    se.public_type_id,
    NULL::VARCHAR AS location,
    CASE 
        WHEN se.public_type_id = (SELECT id FROM public_types WHERE type = 'public') 
        THEN '#4CAF50'
        ELSE '#81C784'
    END AS color,
    se.created_at
FROM actors_events ae
JOIN sub_events se ON se.event_id = ae.event_id
JOIN events e ON ae.event_id = e.id
WHERE se.deleted_at IS NULL
  AND e.deleted_at IS NULL
  AND se.start_date IS NOT NULL

UNION ALL

-- Подсобытия из клубов
SELECT 
    ca.actor_id,
    'sub_event' AS entry_type,
    'club' AS source_type,
    c.id AS source_id,
    c.name AS source_title,
    se.id AS sub_event_id,
    NULL::BIGINT AS calendar_entry_id,
    se.title,
    se.description,
    se.start_date,
    se.start_time,
    se.end_time,
    FALSE AS is_all_day,
    se.public_type_id,
    NULL::VARCHAR AS location,
    CASE 
        WHEN se.public_type_id = (SELECT id FROM public_types WHERE type = 'public') 
        THEN '#2196F3'
        ELSE '#64B5F6'
    END AS color,
    se.created_at
FROM clubs_actors ca
JOIN sub_events se ON se.club_id = ca.club_id
JOIN clubs c ON ca.club_id = c.id
WHERE se.deleted_at IS NULL
  AND c.deleted_at IS NULL
  AND se.start_date IS NOT NULL

UNION ALL

-- Личные произвольные записи Участника (через entity_links)
SELECT 
    el.created_by AS actor_id,
    'personal' AS entry_type,
    'personal' AS source_type,
    el.created_by AS source_id,
    'Личная запись' AS source_title,
    NULL::INTEGER AS sub_event_id,
    ec.id AS calendar_entry_id,
    ec.content_text AS title,
    ec.content_text AS description,
    ec.created_at::DATE AS entry_date,
    NULL::TIME AS start_time,
    NULL::TIME AS end_time,
    TRUE AS is_all_day,
    (SELECT id FROM public_types WHERE type = 'non-public') AS public_type_id,
    NULL::VARCHAR AS location,
    '#607D8B' AS color,
    ec.created_at
FROM entity_content ec
JOIN entity_links el ON ec.entity_link_id = el.id
WHERE ec.content_type = 'note'
  AND el.link_type_id = (SELECT id FROM link_types WHERE code = 'note')
  AND ec.deleted_at IS NULL;

COMMENT ON VIEW v_actor_calendar IS 'Полный календарь участника';

-- ============================================
-- ПРЕДСТАВЛЕНИЕ ДЛЯ ТРАНЗАКЦИЙ (ИСПРАВЛЕНО - УБРАНЫ НЕСУЩЕСТВУЮЩИЕ КОЛОНКИ)
-- ============================================
CREATE OR REPLACE VIEW v_transactions_with_entities AS
SELECT 
    t.id,
    t.transaction_uuid,
    t.transaction_type,
    t.status,
    t.amount,
    t.currency_id,
    cur.code as currency_code,
    cur.symbol as currency_symbol,
    t.from_account_id,
    t.to_account_id,
    t.description,
    t.effective_date,
    t.created_at,
    -- Информация о проекте
    p.id as project_id,
    p.title as project_title,
    -- Информация о событии
    e.id as event_id,
    e.title as event_title,
    -- Информация о клубе
    c.id as club_id,
    c.name as club_name,
    -- Информация об акторе
    a.id as actor_id,
    a.nickname as actor_nickname
FROM transactions t
LEFT JOIN projects p ON t.project_id = p.id
LEFT JOIN events e ON t.event_id = e.id
LEFT JOIN clubs c ON t.club_id = c.id
LEFT JOIN actors a ON t.actor_id = a.id
LEFT JOIN currency cur ON t.currency_id = cur.id;

COMMENT ON VIEW v_transactions_with_entities IS 'Транзакции с информацией о связанных сущностях';

-- ============================================
-- ПРЕДСТАВЛЕНИЕ ДЛЯ КАМПАНИЙ СБОРА СРЕДСТВ
-- ============================================
CREATE OR REPLACE VIEW v_fundraising_campaigns_with_entities AS
SELECT 
    fc.id,
    fc.campaign_uuid,
    fc.title,
    fc.description,
    fc.short_description,
    fc.target_amount,
    fc.target_currency_id,
    cur.code as target_currency_code,
    cur.symbol as target_currency_symbol,
    fc.collected_amount,
    fc.spent_amount,
    fc.donor_count,
    fc.status,
    fc.start_date,
    fc.end_date,
    fc.is_public,
    -- Прогресс
    CASE 
        WHEN fc.target_amount > 0 THEN 
            ROUND((fc.collected_amount / fc.target_amount) * 100, 2)
        ELSE 0 
    END as progress_percent,
    -- Информация о владельце через entity_links
    et.code as owner_entity_type,
    -- Название владельца (если удастся получить)
    CASE 
        WHEN et.code = 'project' THEN (SELECT title FROM projects WHERE id = el.source_entity_id)
        WHEN et.code = 'event' THEN (SELECT title FROM events WHERE id = el.source_entity_id)
        WHEN et.code = 'club' THEN (SELECT name FROM clubs WHERE id = el.source_entity_id)
        WHEN et.code = 'actor' THEN (SELECT nickname FROM actors WHERE id = el.source_entity_id)
        ELSE NULL
    END as owner_name,
    fc.owner_link_id
FROM fundraising_campaigns fc
LEFT JOIN currency cur ON fc.target_currency_id = cur.id
LEFT JOIN entity_links el ON fc.owner_link_id = el.id
LEFT JOIN entity_types et ON el.source_entity_type_id = et.id;

COMMENT ON VIEW v_fundraising_campaigns_with_entities IS 'Кампании сбора средств с информацией о владельцах';

-- ============================================
-- ПРЕДСТАВЛЕНИЕ ДЛЯ ЗАМЕТОК
-- ============================================
CREATE OR REPLACE VIEW v_entity_notes AS
SELECT 
    el.id as link_id,
    el.link_uuid,
    -- Источник
    et_source.code AS source_entity_type,
    el.source_entity_id,
    -- Цель
    et_target.code AS target_entity_type,
    el.target_entity_id,
    -- Заметка
    ec.id AS note_id,
    ec.content_uuid as note_uuid,
    ec.content_text AS note_text,
    ec.created_at,
    ec.created_by,
    a.nickname AS author_name,
    -- Метаданные
    el.metadata
FROM entity_links el
JOIN entity_types et_source ON el.source_entity_type_id = et_source.id
JOIN entity_types et_target ON el.target_entity_type_id = et_target.id
JOIN entity_content ec ON el.id = ec.entity_link_id
LEFT JOIN actors a ON ec.created_by = a.id
WHERE el.link_type_id = (SELECT id FROM link_types WHERE code = 'note')
  AND ec.content_type = 'note'
  AND el.deleted_at IS NULL
  AND ec.deleted_at IS NULL;

COMMENT ON VIEW v_entity_notes IS 'Заметки, привязанные к различным сущностям через универсальные связи';

-- ============================================
-- ПРЕДСТАВЛЕНИЕ ДЛЯ ОЦЕНОК
-- ============================================
CREATE OR REPLACE VIEW v_entity_ratings AS
SELECT 
    el.id as link_id,
    el.link_uuid,
    -- Источник (кто оценил)
    et_source.code AS rater_entity_type,
    el.source_entity_id as rater_id,
    a_source.nickname as rater_name,
    -- Цель (кого оценили)
    et_target.code AS target_entity_type,
    el.target_entity_id as target_id,
    -- Оценка
    (el.metadata->>'rating')::INTEGER as rating_value,
    el.metadata->>'comment' as rating_comment,
    el.created_at,
    el.weight
FROM entity_links el
JOIN entity_types et_source ON el.source_entity_type_id = et_source.id
JOIN entity_types et_target ON el.target_entity_type_id = et_target.id
LEFT JOIN actors a_source ON el.source_entity_id = a_source.id AND et_source.code = 'actor'
WHERE el.link_type_id = (SELECT id FROM link_types WHERE code = 'rating')
  AND el.deleted_at IS NULL;

COMMENT ON VIEW v_entity_ratings IS 'Оценки, привязанные к различным сущностям';

-- ============================================
-- Представления для страницы идей
-- ============================================

-- Представление для идей с информацией об авторе
CREATE OR REPLACE VIEW v_ideas_with_authors AS
SELECT 
    i.id,
    i.idea_uuid,
    i.title,
    i.open_part,
    i.closed_part,
    i.detail_description,
    i.commercial_type_id,
    ct.type as commercial_type,
    i.public_type_id,
    pt.type as public_type,
    i.keywords,
    i.created_at,
    i.updated_at,
    a.id as author_id,
    a.nickname as author_nickname,
    a.actor_type_id as author_type,
    a.color_frame as author_color,
    acs.status_id as author_status_id,
    ast.status as author_status_name
FROM ideas i
LEFT JOIN commercial_types ct ON i.commercial_type_id = ct.id
LEFT JOIN public_types pt ON i.public_type_id = pt.id
LEFT JOIN actors a ON i.author_id = a.id
LEFT JOIN actor_current_statuses acs ON a.id = acs.actor_id
LEFT JOIN actor_statuses ast ON acs.status_id = ast.id
WHERE i.deleted_at IS NULL;

COMMENT ON VIEW v_ideas_with_authors IS 'Идеи с информацией об авторе';

-- Представление для идей с направлениями
CREATE OR REPLACE VIEW v_ideas_with_directions AS
SELECT 
    i.id,
    i.idea_uuid,
    i.title,
    i.created_at,
    d.id as direction_id,
    d.name as direction_name,
    d.category as direction_category
FROM ideas i
LEFT JOIN entity_links el ON el.source_entity_type_id = (SELECT id FROM entity_types WHERE code = 'idea')
    AND el.source_entity_id = i.id
    AND el.link_type_id = (SELECT id FROM link_types WHERE code = 'direction')
    AND el.deleted_at IS NULL
LEFT JOIN directions d ON el.target_entity_type_id = (SELECT id FROM entity_types WHERE code = 'direction')
    AND el.target_entity_id = d.id
WHERE i.deleted_at IS NULL;

COMMENT ON VIEW v_ideas_with_directions IS 'Идеи с привязанными направлениями';

-- Представление для комментариев к идеям
CREATE OR REPLACE VIEW v_idea_comments AS
SELECT 
    el.id as link_id,
    el.source_entity_id as idea_id,
    ec.id as comment_id,
    ec.content_uuid,
    ec.content_text as comment_text,
    ec.created_at as comment_date,
    a.id as author_id,
    a.nickname as author_nickname,
    a.actor_type_id as author_type,
    a.color_frame as author_color,
    acs.status_id as author_status_id,
    ast.status as author_status_name
FROM entity_links el
JOIN entity_content ec ON el.id = ec.entity_link_id
LEFT JOIN actors a ON ec.created_by = a.id
LEFT JOIN actor_current_statuses acs ON a.id = acs.actor_id
LEFT JOIN actor_statuses ast ON acs.status_id = ast.id
WHERE el.source_entity_type_id = (SELECT id FROM entity_types WHERE code = 'idea')
  AND el.link_type_id = (SELECT id FROM link_types WHERE code = 'comment')
  AND el.deleted_at IS NULL
  AND ec.deleted_at IS NULL
ORDER BY ec.created_at DESC;

COMMENT ON VIEW v_idea_comments IS 'Комментарии к идеям';

-- Представление для проектов на основе идей
CREATE OR REPLACE VIEW v_idea_projects AS
SELECT 
    el.source_entity_id as idea_id,
    p.id as project_id,
    p.project_uuid,
    p.title as project_title,
    p.project_status_id,
    ps.status as project_status,
    p.created_at
FROM entity_links el
JOIN projects p ON el.target_entity_type_id = (SELECT id FROM entity_types WHERE code = 'project')
    AND el.target_entity_id = p.id
    AND p.deleted_at IS NULL
LEFT JOIN project_statuses ps ON p.project_status_id = ps.id
WHERE el.source_entity_type_id = (SELECT id FROM entity_types WHERE code = 'idea')
  AND el.link_type_id = (SELECT id FROM link_types WHERE code = 'project_based_on_idea')
  AND el.deleted_at IS NULL
ORDER BY p.created_at DESC;

-- ============================================
-- КОММЕНТАРИИ К ПРЕДСТАВЛЕНИЯм
-- ============================================
COMMENT ON VIEW v_active_projects_summary IS 'Сводная информация по всем активным проектам';
COMMENT ON VIEW v_actor_account_balance IS 'Балансы счетов участников';
COMMENT ON VIEW v_actor_calendar IS 'Полный календарь участника';
COMMENT ON VIEW v_transactions_with_entities IS 'Транзакции с информацией о связанных сущностях';
COMMENT ON VIEW v_fundraising_campaigns_with_entities IS 'Кампании сбора средств с информацией о владельцах';
COMMENT ON VIEW v_entity_notes IS 'Заметки, привязанные к различным сущностям';
COMMENT ON VIEW v_entity_ratings IS 'Оценки, привязанные к различным сущностям';
COMMENT ON VIEW v_idea_projects IS 'Проекты, созданные на основе идей';