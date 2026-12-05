-- ============================================
-- ФАЙЛ: 09_seed_system.sql
-- НАЗНАЧЕНИЕ: Системные данные и тестовые записи
-- ============================================

-- Временно отключаем триггеры для вставки системного пользователя
ALTER TABLE actors DISABLE TRIGGER trigger_set_actors_audit;

-- ============================================
-- СИСТЕМНЫЙ УЧАСТНИК
-- ============================================
INSERT INTO actors (id, nickname, actor_type_id, created_by, updated_by) VALUES 
(1, 'system', (SELECT id FROM actor_types WHERE code = 'organization'), 1, 1);

-- ============================================
-- ТЕСТОВЫЕ УЧАСТНИКИ
-- ============================================
INSERT INTO actors (nickname, actor_type_id, locality_id, created_by, updated_by) VALUES 
('ivan_petrov', (SELECT id FROM actor_types WHERE code = 'person'), 
 (SELECT id FROM localities WHERE name_ru = 'Москва'), 1, 1),

('teatr_moscow', (SELECT id FROM actor_types WHERE code = 'organization'),
 (SELECT id FROM localities WHERE name_ru = 'Москва'), 1, 1),

('art_community', (SELECT id FROM actor_types WHERE code = 'community'),
 (SELECT id FROM localities WHERE name_ru = 'Санкт-Петербург'), 1, 1),

('elena_sidorova', (SELECT id FROM actor_types WHERE code = 'person'),
 (SELECT id FROM localities WHERE name_ru = 'Новосибирск'), 1, 1),

('baykal_club', (SELECT id FROM actor_types WHERE code = 'community'),
 (SELECT id FROM localities WHERE name_ru = 'Улан-Удэ'), 1, 1),

('creative_lab', (SELECT id FROM actor_types WHERE code = 'organization'),
 (SELECT id FROM localities WHERE name_ru = 'Казань'), 1, 1),

('maria_volkova', (SELECT id FROM actor_types WHERE code = 'person'),
 (SELECT id FROM localities WHERE name_ru = 'Екатеринбург'), 1, 1);

-- Включаем триггеры обратно
ALTER TABLE actors ENABLE TRIGGER trigger_set_actors_audit;

-- ============================================
-- РАСШИРЕННАЯ ИНФОРМАЦИЯ О ТЕСТОВЫХ УЧАСТНИКАХ
-- ============================================
-- Физические лица
INSERT INTO actor_details (actor_id, first_name, last_name, email, phone, personal_info) VALUES
((SELECT id FROM actors WHERE nickname = 'ivan_petrov'), 'Иван', 'Петров', 'ivan.petrov@example.com', '+79161234567', 'Режиссёр и сценарист, работаю в жанре документального кино'),
((SELECT id FROM actors WHERE nickname = 'elena_sidorova'), 'Елена', 'Сидорова', 'elena.s@example.com', '+79169876543', 'Художник-иллюстратор, работаю с детскими книгами'),
((SELECT id FROM actors WHERE nickname = 'maria_volkova'), 'Мария', 'Волкова', 'm.volkova@example.com', '+79223334455', 'Хореограф, руководитель танцевальной студии');

-- Организации
INSERT INTO actor_details (actor_id, full_title, email, phone, director_name, director_lastname, ogrn, inn) VALUES
((SELECT id FROM actors WHERE nickname = 'teatr_moscow'), 'Московский драматический театр', 'info@teatr.ru', '+74951234567', 'Алексей', 'Иванов', '1234567890123', '7712345678'),
((SELECT id FROM actors WHERE nickname = 'creative_lab'), 'Творческая лаборатория "Арт-Техно"', 'lab@art-techno.ru', '+78431234567', 'Дмитрий', 'Смирнов', '1234567890123', '1612345678');

-- Сообщества
INSERT INTO actor_details (actor_id, full_title, email, phone, director_name, director_lastname) VALUES
((SELECT id FROM actors WHERE nickname = 'art_community'), 'Арт-сообщество "Новый город"', 'art.community@mail.ru', '+78121234567', 'Анна', 'Козлова'),
((SELECT id FROM actors WHERE nickname = 'baykal_club'), 'Клуб любителей Байкала', 'baikal@club.ru', '+73012223344', 'Сергей', 'Байкалов');

-- ============================================
-- ТВОРЧЕСКИЕ ЦЕНТРЫ
-- ============================================
INSERT INTO creative_centers (name, locality_id, level, description) VALUES
('Творческий центр Республики Бурятия', 
 (SELECT id FROM localities WHERE name_ru = 'Улан-Удэ'), 'regional', 'Творческий центр Республики Бурятия'),

('Творческий центр города Улан-Удэ',
 (SELECT id FROM localities WHERE name_ru = 'Улан-Удэ'), 'local', 'Творческий центр города Улан-Удэ'),

('Творческий центр города Северобайкальск',
 (SELECT id FROM localities WHERE name_ru = 'Северобайкальск'), 'local', 'Творческий центр города Северобайкальск'),

('Московский городской творческий центр',
 (SELECT id FROM localities WHERE name_ru = 'Москва'), 'regional', 'Московский городской творческий центр'),

('Сибирский творческий центр',
 (SELECT id FROM localities WHERE name_ru = 'Новосибирск'), 'regional', 'Сибирский творческий центр');

-- ============================================
-- КЛУБЫ
-- ============================================
INSERT INTO clubs (public_type_id, name, description, direction_id, director_id, created_by, updated_by) VALUES
((SELECT id FROM public_types WHERE type = 'public'), 'Разработчики платформы', 'Клуб разработчиков данной платформы',
 (SELECT id FROM directions WHERE name = 'Разработка игр' AND category = 'Информационные технологии'),
 (SELECT id FROM actors WHERE nickname = 'ivan_petrov'), 1, 1),

((SELECT id FROM public_types WHERE type = 'public'), 'Кинолюбители', 'Клуб любителей кино',
 (SELECT id FROM directions WHERE name = 'Художественное кино'),
 (SELECT id FROM actors WHERE nickname = 'elena_sidorova'), 1, 1),

((SELECT id FROM public_types WHERE type = 'public'), 'Байкальская рыбалка', 'Клуб любителей порыбачить на Байкале',
 (SELECT id FROM directions WHERE name = 'Социальное творчество'),
 (SELECT id FROM actors WHERE nickname = 'baykal_club'), 1, 1),

((SELECT id FROM public_types WHERE type = 'non-public'), 'Театральная мастерская', 'Закрытый клуб театральных деятелей',
 (SELECT id FROM directions WHERE name = 'Драматический театр'),
 (SELECT id FROM actors WHERE nickname = 'teatr_moscow'), 1, 1),

((SELECT id FROM public_types WHERE type = 'public'), 'Цифровые художники', 'Клуб художников, работающих в цифровых технологиях',
 (SELECT id FROM directions WHERE name = 'Цифровая живопись'),
 (SELECT id FROM actors WHERE nickname = 'maria_volkova'), 1, 1);

-- ============================================
-- ГРУППЫ (пропускаем, так как нужны project_id или event_id)
-- ============================================
-- Группы будут создаваться позже, когда появятся проекты и события
-- INSERT INTO groups (name, group_type_id, project_id, created_by, updated_by) VALUES ...

-- ============================================
-- СВЯЗИ УЧАСТНИКОВ С КЛУБАМИ
-- ============================================
INSERT INTO clubs_actors (club_id, actor_id, is_activist, joined_at) VALUES
((SELECT id FROM clubs WHERE name = 'Разработчики платформы'), (SELECT id FROM actors WHERE nickname = 'ivan_petrov'), TRUE, CURRENT_TIMESTAMP),
((SELECT id FROM clubs WHERE name = 'Разработчики платформы'), (SELECT id FROM actors WHERE nickname = 'elena_sidorova'), FALSE, CURRENT_TIMESTAMP),
((SELECT id FROM clubs WHERE name = 'Кинолюбители'), (SELECT id FROM actors WHERE nickname = 'ivan_petrov'), TRUE, CURRENT_TIMESTAMP),
((SELECT id FROM clubs WHERE name = 'Кинолюбители'), (SELECT id FROM actors WHERE nickname = 'teatr_moscow'), FALSE, CURRENT_TIMESTAMP),
((SELECT id FROM clubs WHERE name = 'Байкальская рыбалка'), (SELECT id FROM actors WHERE nickname = 'baykal_club'), TRUE, CURRENT_TIMESTAMP),
((SELECT id FROM clubs WHERE name = 'Цифровые художники'), (SELECT id FROM actors WHERE nickname = 'maria_volkova'), TRUE, CURRENT_TIMESTAMP);

-- ============================================
-- ПРОВЕРКА
-- ============================================
DO $$
DECLARE
    v_system_id INTEGER;
    v_count INTEGER;
BEGIN
    SELECT id INTO v_system_id FROM actors WHERE nickname = 'system';
    RAISE NOTICE 'Системный пользователь создан с ID: %', v_system_id;
    
    SELECT COUNT(*) INTO v_count FROM actors WHERE nickname NOT IN ('system');
    RAISE NOTICE 'Создано тестовых участников: %', v_count;
    
    SELECT COUNT(*) INTO v_count FROM clubs;
    RAISE NOTICE 'Создано клубов: %', v_count;
    
    SELECT COUNT(*) INTO v_count FROM creative_centers;
    RAISE NOTICE 'Создано творческих центров: %', v_count;
END $$;