-- ============================================
-- ФАЙЛ: 08_seed_elections.sql
-- НАЗНАЧЕНИЕ: Справочники для системы выборов
-- ============================================

TRUNCATE TABLE election_campaign_types CASCADE;
TRUNCATE TABLE election_campaign_statuses CASCADE;
TRUNCATE TABLE participation_statuses CASCADE;
TRUNCATE TABLE election_roles CASCADE;
TRUNCATE TABLE election_notification_types CASCADE;
TRUNCATE TABLE notification_responses CASCADE;
TRUNCATE TABLE appointment_types CASCADE;

-- ============================================
-- ТИПЫ ВЫБОРНЫХ КАМПАНИЙ
-- ============================================
INSERT INTO election_campaign_types (code, name_ru, name_en, description) VALUES
('main', 'Основные выборы', 'Main election', 'Ежегодные основные выборы с 1 по 20 февраля'),
('additional', 'Дополнительные выборы', 'Additional election', 'Внеочередные выборы, инициируемые руководством'),
('by_election', 'Довыборы', 'By-election', 'Повторные выборы при равенстве голосов'),
('club', 'Выборы председателя клуба', 'Club chairman election', 'Выборы председателя клуба среди активистов');

-- ============================================
-- СТАТУСЫ ВЫБОРНЫХ КАМПАНИЙ
-- ============================================
INSERT INTO election_campaign_statuses (code, name_ru, name_en, description) VALUES
('draft', 'Черновик', 'Draft', 'Кампания создана, но не запущена'),
('pending', 'Ожидание', 'Pending', 'Кампания ожидает начала'),
('nomination', 'Выдвижение', 'Nomination', 'Период выдвижения кандидатов'),
('voting', 'Голосование', 'Voting', 'Период голосования'),
('counting', 'Подсчёт голосов', 'Counting', 'Подсчёт результатов'),
('completed', 'Завершена', 'Completed', 'Кампания успешно завершена'),
('cancelled', 'Отменена', 'Cancelled', 'Кампания отменена'),
('archived', 'В архиве', 'Archived', 'Кампания в архиве (старше 2 месяцев)');

-- ============================================
-- СТАТУСЫ УЧАСТИЯ
-- ============================================
INSERT INTO participation_statuses (code, name_ru, name_en, description) VALUES
('pending', 'Ожидание', 'Pending', 'Участник ожидает решения'),
('active', 'Активен', 'Active', 'Участник активен в кампании'),
('declined', 'Отказался', 'Declined', 'Участник отказался от участия'),
('dropped_out', 'Выбыл', 'Dropped out', 'Участник выбыл в процессе'),
('withdrawn', 'Отозван', 'Withdrawn', 'Участник отозван административно'),
('inactive', 'Неактивен', 'Inactive', 'Участник неактивен в данной кампании');

-- ============================================
-- РОЛИ УЧАСТНИКОВ
-- ============================================
INSERT INTO election_roles (code, name_ru, name_en, description) VALUES
('potential', 'Потенциальный участник', 'Potential', 'Может стать участником'),
('active', 'Активный участник', 'Active', 'Активный участник выборов'),
('candidate', 'Кандидат', 'Candidate', 'Выдвинут в кандидаты'),
('voter', 'Выборщик', 'Voter', 'Имеет право голоса'),
('winner', 'Победитель', 'Winner', 'Победитель выборов');

-- ============================================
-- ТИПЫ УВЕДОМЛЕНИЙ
-- ============================================
INSERT INTO election_notification_types (code, name_ru, name_en, template_text) VALUES
('invitation', 'Приглашение', 'Invitation', 'С {start_date} по {end_date} пройдут выборы {status_name}. Хотите ли вы участвовать в выборах?'),
('reminder', 'Напоминание', 'Reminder', 'Напоминаем: до окончания выдвижения кандидатов осталось {days_left} дней'),
('candidate_offer', 'Предложение стать кандидатом', 'Candidate offer', 'Стать кандидатом, быть только выборщиком, спросить позже, не участвовать в выборах'),
('voting', 'Голосование', 'Voting', 'С {start_date} по {end_date} проходят выборы {status_name}. Кандидатами являются: {candidates_list}. Вы можете выбрать одного из кандидатов.'),
('results', 'Результаты', 'Results', 'С {start_date} по {end_date} проходили выборы {status_name}. Кандидатами были: {candidates_with_votes}. Статус {status_name} получил {winner_name}.');

-- ============================================
-- ВАРИАНТЫ ОТВЕТОВ
-- ============================================
INSERT INTO notification_responses (code, name_ru, name_en, description) VALUES
('yes', 'Да', 'Yes', 'Согласие на участие'),
('no', 'Нет', 'No', 'Отказ от участия'),
('later', 'Спросить позже', 'Ask later', 'Отложить решение'),
('candidate', 'Стать кандидатом', 'Become candidate', 'Желание быть кандидатом'),
('voter', 'Быть выборщиком', 'Be voter', 'Желание быть только выборщиком'),
('decline', 'Отказаться от выбора', 'Decline', 'Отказ от выбора'),
('postpone', 'Отложить решение', 'Postpone', 'Отложить голосование');

-- ============================================
-- ТИПЫ НАЗНАЧЕНИЙ
-- ============================================
INSERT INTO appointment_types (code, name_ru, name_en, description) VALUES
('manual', 'Ручное назначение', 'Manual appointment', 'Назначение через механизм offers/negotiations'),
('automatic', 'Автоматическое назначение', 'Automatic appointment', 'Назначение платформой по условиям'),
('election', 'Выборы', 'Election', 'Назначение по результатам выборов');