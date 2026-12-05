-- ============================================
-- ФАЙЛ: 05_seed_directions_functions.sql
-- НАЗНАЧЕНИЕ: Связи между направлениями и функциями
-- ============================================

TRUNCATE TABLE directions_functions CASCADE;

-- ============================================
-- 1. КИНО и ВИДЕОПРОИЗВОДСТВО
-- ============================================

-- Художественное кино
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Художественное кино' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Режиссёр', 'Сценарист', 'Оператор-постановщик', 'Актёр', 'Актёр кино',
            'Художник-постановщик', 'Художник по костюмам', 'Художник по гриму',
            'Композитор саундтреков', 'Звукорежиссёр кино', 'Звукорежиссёр', 'Монтажёр',
            'Продюсер', 'Каскадёр', 'VFX-художник', 'Осветитель'
        );
        RAISE NOTICE 'Добавлены функции для направления "Художественное кино"';
    ELSE
        RAISE NOTICE 'Направление "Художественное кино" не найдено, пропускаем';
    END IF;
END $$;

-- Документальное кино
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Документальное кино' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Режиссёр', 'Оператор-постановщик', 'Сценарист', 'Звукорежиссёр',
            'Монтажёр', 'Фотограф-документалист', 'Продюсер'
        );
        RAISE NOTICE 'Добавлены функции для направления "Документальное кино"';
    ELSE
        RAISE NOTICE 'Направление "Документальное кино" не найдено, пропускаем';
    END IF;
END $$;

-- Анимационное кино
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Анимационное кино' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Режиссёр', 'Сценарист', 'Аниматор', 'Аниматор 2D', 'Аниматор 3D',
            'Художник-мультипликатор', 'Иллюстратор', 'Композитор саундтреков',
            'Звукорежиссёр', 'Актер озвучивания'
        );
        RAISE NOTICE 'Добавлены функции для направления "Анимационное кино"';
    ELSE
        RAISE NOTICE 'Направление "Анимационное кино" не найдено, пропускаем';
    END IF;
END $$;

-- ============================================
-- 2. ТЕАТР
-- ============================================

-- Драматический театр
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Драматический театр' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Режиссёр', 'Актёр', 'Драматург', 'Художник-постановщик театра',
            'Художник по костюмам', 'Художник по свету', 'Бутафор', 'Гримёр',
            'Костюмер', 'Звукорежиссёр', 'Помощник режиссёра'
        );
        RAISE NOTICE 'Добавлены функции для направления "Драматический театр"';
    ELSE
        RAISE NOTICE 'Направление "Драматический театр" не найдено, пропускаем';
    END IF;
END $$;

-- Музыкальный театр
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Музыкальный театр' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Режиссёр', 'Актёр', 'Вокалист', 'Хореограф', 'Дирижёр',
            'Композитор', 'Художник по костюмам', 'Художник по свету',
            'Музыкант-инструменталист', 'Художник-постановщик'
        );
        RAISE NOTICE 'Добавлены функции для направления "Музыкальный театр"';
    ELSE
        RAISE NOTICE 'Направление "Музыкальный театр" не найдено, пропускаем';
    END IF;
END $$;

-- ============================================
-- 3. ТАНЕЦ
-- ============================================

-- Современный танец
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Современный танец' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Хореограф', 'Танцор', 'Художник по свету', 'Художник по костюмам',
            'Композитор', 'Звукорежиссёр'
        );
        RAISE NOTICE 'Добавлены функции для направления "Современный танец"';
    ELSE
        RAISE NOTICE 'Направление "Современный танец" не найдено, пропускаем';
    END IF;
END $$;

-- Классический балет
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Классический балет' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Балетмейстер', 'Хореограф', 'Танцор', 'Художник по костюмам',
            'Художник по свету', 'Композитор', 'Дирижёр'
        );
        RAISE NOTICE 'Добавлены функции для направления "Классический балет"';
    ELSE
        RAISE NOTICE 'Направление "Классический балет" не найдено, пропускаем';
    END IF;
END $$;

-- ============================================
-- 4. МУЗЫКА
-- ============================================

-- Симфоническая музыка
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Симфоническая музыка' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Композитор', 'Дирижёр', 'Аранжировщик', 'Музыкант-инструменталист',
            'Скрипач', 'Пианист/Клавишник'
        );
        RAISE NOTICE 'Добавлены функции для направления "Симфоническая музыка"';
    ELSE
        RAISE NOTICE 'Направление "Симфоническая музыка" не найдено, пропускаем';
    END IF;
END $$;

-- Электронная музыка
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Электронная музыка' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Композитор', 'Саунд-продюсер', 'Звукорежиссёр', 'Звукоинженер',
            'Саунд-дизайнер', 'Аранжировщик', 'Пианист/Клавишник'
        );
        RAISE NOTICE 'Добавлены функции для направления "Электронная музыка"';
    ELSE
        RAISE NOTICE 'Направление "Электронная музыка" не найдено, пропускаем';
    END IF;
END $$;

-- Джазовая музыка
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Джазовая музыка' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Композитор', 'Аранжировщик', 'Музыкант-инструменталист',
            'Пианист/Клавишник', 'Гитарист', 'Бас-гитарист', 'Барабанщик', 'Вокалист'
        );
        RAISE NOTICE 'Добавлены функции для направления "Джазовая музыка"';
    ELSE
        RAISE NOTICE 'Направление "Джазовая музыка" не найдено, пропускаем';
    END IF;
END $$;

-- Саундтреки
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Саундтреки' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Композитор саундтреков', 'Композитор', 'Аранжировщик',
            'Саунд-дизайнер', 'Звукорежиссёр', 'Дирижёр'
        );
        RAISE NOTICE 'Добавлены функции для направления "Саундтреки"';
    ELSE
        RAISE NOTICE 'Направление "Саундтреки" не найдено, пропускаем';
    END IF;
END $$;

-- ============================================
-- 5. ИЗОБРАЗИТЕЛЬНОЕ ИСКУССТВО
-- ============================================

-- Станковая живопись
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Станковая живопись' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Художник-живописец', 'Художник', 'Художник по свету'
        );
        RAISE NOTICE 'Добавлены функции для направления "Станковая живопись"';
    ELSE
        RAISE NOTICE 'Направление "Станковая живопись" не найдено, пропускаем';
    END IF;
END $$;

-- Книжная иллюстрация
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Книжная иллюстрация' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Иллюстратор', 'Художник-живописец', 'Графический дизайнер'
        );
        RAISE NOTICE 'Добавлены функции для направления "Книжная иллюстрация"';
    ELSE
        RAISE NOTICE 'Направление "Книжная иллюстрация" не найдено, пропускаем';
    END IF;
END $$;

-- 3D-моделирование
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = '3D-моделирование' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            '3D-моделлер', '3D-скульптор', 'Риггер', 'Аниматор 3D',
            'Художник-живописец', 'Художник по свету'
        );
        RAISE NOTICE 'Добавлены функции для направления "3D-моделирование"';
    ELSE
        RAISE NOTICE 'Направление "3D-моделирование" не найдено, пропускаем';
    END IF;
END $$;

-- Художественная фотография
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Художественная фотография' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Фотограф', 'Художник-живописец', 'Художник по свету'
        );
        RAISE NOTICE 'Добавлены функции для направления "Художественная фотография"';
    ELSE
        RAISE NOTICE 'Направление "Художественная фотография" не найдено, пропускаем';
    END IF;
END $$;

-- ============================================
-- 6. ДИЗАЙН
-- ============================================

-- Брендинг
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Брендинг' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Графический дизайнер', 'Арт-директор', 'Маркетолог',
            'Копирайтер', 'SMM-специалист', 'PR-менеджер'
        );
        RAISE NOTICE 'Добавлены функции для направления "Брендинг"';
    ELSE
        RAISE NOTICE 'Направление "Брендинг" не найдено, пропускаем';
    END IF;
END $$;

-- Веб-дизайн
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Веб-дизайн' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Веб-дизайнер', 'Дизайнер интерфейсов (UI/UX)', 'Графический дизайнер',
            'Веб-разработчик', 'Фронтенд-разработчик'
        );
        RAISE NOTICE 'Добавлены функции для направления "Веб-дизайн"';
    ELSE
        RAISE NOTICE 'Направление "Веб-дизайн" не найдено, пропускаем';
    END IF;
END $$;

-- Дизайн одежды
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Дизайн одежды' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Дизайнер одежды', 'Модельер', 'Художник по костюмам'
        );
        RAISE NOTICE 'Добавлены функции для направления "Дизайн одежды"';
    ELSE
        RAISE NOTICE 'Направление "Дизайн одежды" не найдено, пропускаем';
    END IF;
END $$;

-- Дизайн интерьеров
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Жилые интерьеры' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Дизайнер интерьеров', 'Архитектор', '3D-моделлер'
        );
        RAISE NOTICE 'Добавлены функции для направления "Жилые интерьеры"';
    ELSE
        RAISE NOTICE 'Направление "Жилые интерьеры" не найдено, пропускаем';
    END IF;
END $$;

-- ============================================
-- 7. ИНФОРМАЦИОННЫЕ ТЕХНОЛОГИИ
-- ============================================

-- Создание сайтов
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Создание сайтов' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Веб-разработчик', 'Веб-дизайнер', 'Дизайнер интерфейсов (UI/UX)',
            'Программист', 'Тестировщик', 'Копирайтер'
        );
        RAISE NOTICE 'Добавлены функции для направления "Создание сайтов"';
    ELSE
        RAISE NOTICE 'Направление "Создание сайтов" не найдено, пропускаем';
    END IF;
END $$;

-- Разработка игр
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Разработка игр' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Разработчик игр', 'Геймдизайнер', 'Левел-дизайнер', 'Сценарист',
            '3D-моделлер', 'Аниматор игровой', 'Художник по свету', 'VFX-художник',
            'Композитор саундтреков', 'Саунд-дизайнер', 'Тестировщик игр'
        );
        RAISE NOTICE 'Добавлены функции для направления "Разработка игр"';
    ELSE
        RAISE NOTICE 'Направление "Разработка игр" не найдено, пропускаем';
    END IF;
END $$;

-- Создание моделей ИИ
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Создание моделей ИИ' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Программист', 'Инженер компьютерного зрения', 'Разработчик игр'
        );
        RAISE NOTICE 'Добавлены функции для направления "Создание моделей ИИ"';
    ELSE
        RAISE NOTICE 'Направление "Создание моделей ИИ" не найдено, пропускаем';
    END IF;
END $$;

-- ============================================
-- 8. ИГРОВОЕ ТВОРЧЕСТВО
-- ============================================

-- Настольные ролевые игры
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Настольные ролевые игры' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Геймдизайнер', 'Сценарист', 'Иллюстратор', 'Писатель-фантаст'
        );
        RAISE NOTICE 'Добавлены функции для направления "Настольные ролевые игры"';
    ELSE
        RAISE NOTICE 'Направление "Настольные ролевые игры" не найдено, пропускаем';
    END IF;
END $$;

-- Эскейп-румы
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Эскейп-румы' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Сценарист', 'Геймдизайнер', 'Режиссёр', 'Актёр', 'Художник-постановщик'
        );
        RAISE NOTICE 'Добавлены функции для направления "Эскейп-румы"';
    ELSE
        RAISE NOTICE 'Направление "Эскейп-румы" не найдено, пропускаем';
    END IF;
END $$;

-- ============================================
-- 9. КУЛЬТУРНО-МАССОВЫЕ МЕРОПРИЯТИЯ
-- ============================================

-- Свадьбы
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Свадьбы' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Event-менеджер', 'Ведущий', 'Фотограф', 'Видеограф', 'Декоратор',
            'Художник по свету', 'Звукооператор', 'Флорист', 'Стилист', 'Гримёр'
        );
        RAISE NOTICE 'Добавлены функции для направления "Свадьбы"';
    ELSE
        RAISE NOTICE 'Направление "Свадьбы" не найдено, пропускаем';
    END IF;
END $$;

-- Фестивали
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Фестивали' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Event-менеджер', 'Продюсер', 'Координатор', 'Звукорежиссёр',
            'Художник по свету', 'Режиссёр', 'Художник-постановщик'
        );
        RAISE NOTICE 'Добавлены функции для направления "Фестивали"';
    ELSE
        RAISE NOTICE 'Направление "Фестивали" не найдено, пропускаем';
    END IF;
END $$;

-- ============================================
-- 10. ЛИТЕРАТУРА
-- ============================================

-- Роман
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Роман' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Писатель', 'Писатель-фантаст', 'Редактор', 'Литературный редактор'
        );
        RAISE NOTICE 'Добавлены функции для направления "Роман"';
    ELSE
        RAISE NOTICE 'Направление "Роман" не найдено, пропускаем';
    END IF;
END $$;

-- Пьеса для театра
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Пьеса для театра' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Драматург', 'Сценарист', 'Редактор', 'Писатель'
        );
        RAISE NOTICE 'Добавлены функции для направления "Пьеса для театра"';
    ELSE
        RAISE NOTICE 'Направление "Пьеса для театра" не найдено, пропускаем';
    END IF;
END $$;

-- ============================================
-- 11. НАРОДНОЕ ТВОРЧЕСТВО
-- ============================================

-- Гончарное дело
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Гончарное дело' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Гончар', 'Мастер народных ремёсел', 'Скульптор'
        );
        RAISE NOTICE 'Добавлены функции для направления "Гончарное дело"';
    ELSE
        RAISE NOTICE 'Направление "Гончарное дело" не найдено, пропускаем';
    END IF;
END $$;

-- Художественная ковка
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Художественная ковка' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Кузнец', 'Мастер народных ремёсел'
        );
        RAISE NOTICE 'Добавлены функции для направления "Художественная ковка"';
    ELSE
        RAISE NOTICE 'Направление "Художественная ковка" не найдено, пропускаем';
    END IF;
END $$;

-- ============================================
-- 12. ТЕХНИЧЕСКОЕ ТВОРЧЕСТВО
-- ============================================

-- Кинетические скульптуры
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Кинетические скульптуры' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Инженер', 'Скульптор', 'Художник-живописец', 'Программист'
        );
        RAISE NOTICE 'Добавлены функции для направления "Кинетические скульптуры"';
    ELSE
        RAISE NOTICE 'Направление "Кинетические скульптуры" не найдено, пропускаем';
    END IF;
END $$;

-- Авиамоделирование
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Авиамоделирование' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Инженер', '3D-моделлер'
        );
        RAISE NOTICE 'Добавлены функции для направления "Авиамоделирование"';
    ELSE
        RAISE NOTICE 'Направление "Авиамоделирование" не найдено, пропускаем';
    END IF;
END $$;

-- ============================================
-- 13. ТЕХНОЛОГИЧЕСКОЕ ТВОРЧЕСТВО
-- ============================================

-- ИИ-арт
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'ИИ-арт' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Генеративный художник', 'Программист', 'Цифровой художник',
            'Инженер компьютерного зрения'
        );
        RAISE NOTICE 'Добавлены функции для направления "ИИ-арт"';
    ELSE
        RAISE NOTICE 'Направление "ИИ-арт" не найдено, пропускаем';
    END IF;
END $$;

-- Виртуальные выставки
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Виртуальные выставки' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'VR/AR-разработчик', '3D-моделлер', 'Программист',
            'Геймдизайнер', 'Куратор'
        );
        RAISE NOTICE 'Добавлены функции для направления "Виртуальные выставки"';
    ELSE
        RAISE NOTICE 'Направление "Виртуальные выставки" не найдено, пропускаем';
    END IF;
END $$;

-- ============================================
-- 14. СОЦИАЛЬНОЕ ТВОРЧЕСТВО
-- ============================================

-- Муралы
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Муралы' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Художник-живописец', 'Художник', 'Мастер народных ремёсел'
        );
        RAISE NOTICE 'Добавлены функции для направления "Муралы"';
    ELSE
        RAISE NOTICE 'Направление "Муралы" не найдено, пропускаем';
    END IF;
END $$;

-- Выставочное кураторство
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Выставочное кураторство' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Куратор', 'Арт-директор', 'Художник-живописец'
        );
        RAISE NOTICE 'Добавлены функции для направления "Выставочное кураторство"';
    ELSE
        RAISE NOTICE 'Направление "Выставочное кураторство" не найдено, пропускаем';
    END IF;
END $$;

-- ============================================
-- 15. СИНТЕТИЧЕСКОЕ ИСКУССТВО
-- ============================================

-- Интерактивные инсталляции
DO $$
DECLARE
    v_direction_id INTEGER;
BEGIN
    SELECT id INTO v_direction_id FROM directions WHERE name = 'Интерактивные инсталляции' LIMIT 1;
    IF v_direction_id IS NOT NULL THEN
        INSERT INTO directions_functions (direction_id, function_id)
        SELECT v_direction_id, id
        FROM functions 
        WHERE title IN (
            'Медиахудожник', 'Программист', 'Художник-живописец', 'Художник по свету',
            'Саунд-дизайнер', 'Инженер'
        );
        RAISE NOTICE 'Добавлены функции для направления "Интерактивные инсталляции"';
    ELSE
        RAISE NOTICE 'Направление "Интерактивные инсталляции" не найдено, пропускаем';
    END IF;
END $$;

-- Финальное уведомление
DO $$
BEGIN
    RAISE NOTICE '============================================';
    RAISE NOTICE 'Завершено добавление связей направлений и функций';
    RAISE NOTICE '============================================';
END $$;