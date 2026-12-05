-- ============================================
-- ФАЙЛ: 00_seed_core.sql
-- НАЗНАЧЕНИЕ: Базовые справочники
-- ============================================

-- Очистка таблиц (для повторного выполнения)
TRUNCATE TABLE currency CASCADE;
TRUNCATE TABLE actor_access_levels CASCADE;
TRUNCATE TABLE entity_types CASCADE;
TRUNCATE TABLE link_types CASCADE;
TRUNCATE TABLE locality_types CASCADE;
TRUNCATE TABLE region_types CASCADE;
TRUNCATE TABLE district_types CASCADE;

-- ============================================
-- ВАЛЮТЫ
-- ============================================
INSERT INTO currency (code, name, symbol, is_crypto, is_base_currency, decimal_places) VALUES
('RUB', 'Российский рубль', '₽', FALSE, FALSE, 2),
('USD', 'Доллар США', '$', FALSE, FALSE, 2),
('EUR', 'Евро', '€', FALSE, FALSE, 2),
('COIN', 'Коин', '¤', TRUE, TRUE, 8),
('GBP', 'Фунт стерлингов', '£', FALSE, FALSE, 2),
('CNY', 'Китайский юань', '¥', FALSE, FALSE, 2),
('JPY', 'Японская иена', '¥', FALSE, FALSE, 0),
('CHF', 'Швейцарский франк', 'Fr', FALSE, FALSE, 2);

-- ============================================
-- УРОВНИ ДОСТУПА
-- ============================================
INSERT INTO actor_access_levels (level, description) VALUES
('super_admin', 'Полный доступ ко всем функциям'),
('center_admin', 'Администратор платформы'),
('project_lead', 'Руководитель проекта'),
('event_manager', 'Менеджер событий'),
('resource_manager', 'Управление ресурсами'),
('member', 'Обычный участник'),
('guest', 'Гостевой доступ');

-- ============================================
-- БАЗОВЫЕ ТИПЫ СУЩНОСТЕЙ
-- ============================================
INSERT INTO entity_types (code, table_name, description) VALUES
    ('actor', 'actors', 'Участники платформы'),
    ('project', 'projects', 'Творческие проекты'),
    ('event', 'events', 'События и мероприятия'),
    ('club', 'clubs', 'Клубы по интересам'),
    ('sub_event', 'sub_events', 'Подсобытия внутри проектов и событий'),
    ('need', 'needs', 'Потребности'),
    ('request', 'requests', 'Запросы'),
    ('offer', 'offers', 'Предложения'),
    ('negotiation', 'negotiations', 'Переговоры'),
    ('contract', 'contracts', 'Контракты'),
    ('venue', 'venues', 'Локации'),
    ('matresource', 'matresources', 'Материальные ресурсы'),
    ('finresource', 'finresources', 'Финансовые ресурсы'),
    ('service', 'services', 'Услуги'),
    ('idea', 'ideas', 'Идеи'),
    ('topic', 'topics', 'Темы для обсуждения'),
    ('comment', 'entity_content', 'Комментарии к сущностям'),
    ('fundraising_campaign', 'fundraising_campaigns', 'Кампании сбора средств'),
    ('donation', 'donations', 'Пожертвования'),
    ('election_campaign', 'election_campaigns', 'Выборные кампании'),
    ('calendar_entry', 'calendar_entries', 'Календарные записи')
ON CONFLICT (code) DO NOTHING;

-- ============================================
-- БАЗОВЫЕ ТИПЫ СВЯЗЕЙ
-- ============================================
INSERT INTO link_types (code, name_ru, name_en, description, allows_metadata, allows_content) VALUES
    ('direction', 'Направление', 'Direction', 'Связь с творческим направлением', TRUE, FALSE),
    ('function', 'Функция', 'Function', 'Связь с функцией/компетенцией', TRUE, FALSE),
    ('participant', 'Участник', 'Participant', 'Участие в проекте/событии', TRUE, FALSE),
    ('owner', 'Владелец', 'Owner', 'Отношение владения', TRUE, FALSE),
    ('comment', 'Комментарий', 'Comment', 'Комментарии к сущностям', TRUE, TRUE),
    ('rating', 'Оценка', 'Rating', 'Оценки и рейтинги', TRUE, FALSE),
    ('bookmark', 'Закладка', 'Bookmark', 'Закладки и избранное', TRUE, FALSE),
    ('note', 'Заметка', 'Note', 'Заметки к сущностям', TRUE, TRUE),
    ('attachment', 'Вложение', 'Attachment', 'Прикрепленные файлы', TRUE, TRUE),
    ('project_based_on_idea', 'Проект на основе идеи', 'Project Based On Idea', 'Проект создан на основе идеи', FALSE, FALSE),
    ('event_based_on_idea', 'Событие на основе идеи', 'Event Based On Idea', 'Событие создано на основе идеи', FALSE, FALSE),
    ('verification', 'Верификация', 'Verification', 'Отметки о проверке сущности (платформа, куратор, руководитель ТЦ)', TRUE, FALSE)
ON CONFLICT (code) DO NOTHING;

-- ============================================
-- ТИПЫ НАСЕЛЁННЫХ ПУНКТОВ
-- ============================================
INSERT INTO locality_types (code, name_ru, name_en, description) VALUES
('megalopolis', 'мегаполис', 'megalopolis', 'Крупнейшие города мира с населением более 10 млн'),
('metropolis', 'метрополис', 'metropolis', 'Крупные города с населением 1-10 млн'),
('big_city', 'большой город', 'big city', 'Города с населением 250 тыс. - 1 млн'),
('city', 'город', 'city', 'Города с населением 50-250 тыс.'),
('small_city', 'малый город', 'small city', 'Города до 50 тыс. жителей'),
('big_town', 'большой посёлок', 'big town', 'Посёлки 20-50 тыс.'),
('town', 'посёлок', 'town', 'Посёлки 3-20 тыс.'),
('small_town', 'малый посёлок', 'small town', 'Посёлки 1-3 тыс.'),
('big_village', 'большое село', 'big village', 'Сёла 1-10 тыс.'),
('village', 'село', 'village', 'Деревни 100-1000 жителей'),
('small_village', 'малое село', 'small village', 'Сёла 10-100 жителей'),
('hamlet', 'хутор', 'hamlet', 'Хутора до 100 жителей'),
('ulus', 'улус', 'ulus', 'Улусы до 2000 жителей');

-- ============================================
-- ТИПЫ РЕГИОНОВ
-- ============================================
INSERT INTO region_types (code, name_ru, name_en, description) VALUES
('state', 'штат', 'state', 'Штаты (США, Индия, Австралия)'),
('province', 'провинция', 'province', 'Провинции (Канада, Китай)'),
('oblast', 'область', 'oblast', 'Области (Россия, Украина, Беларусь)'),
('krai', 'край', 'krai', 'Края (Россия)'),
('republic', 'республика', 'republic', 'Республики в составе федераций'),
('autonomous_okrug', 'автономный округ', 'autonomous okrug', 'Автономные округа'),
('federal_city', 'город федерального значения', 'federal city', 'Города федерального значения'),
('region', 'регион', 'region', 'Регионы общего типа');

-- ============================================
-- ТИПЫ РАЙОНОВ
-- ============================================
INSERT INTO district_types (code, name_ru, name_en, description) VALUES
('district', 'район', 'district', 'Административный район'),
('county', 'округ', 'county', 'Округ (США, Великобритания)'),
('borough', 'боро', 'borough', 'Боро (Великобритания, Нью-Йорк)');