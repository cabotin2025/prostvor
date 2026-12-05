DO $$
DECLARE
    v_ulanude_id INTEGER;
    v_severobaykalsk_id INTEGER;
    v_ivan_id INTEGER;
    v_elena_id INTEGER;
    v_maria_id INTEGER;
    v_lab_id INTEGER;
    v_baykal_id INTEGER;
    v_direction1_id INTEGER;
    v_direction2_id INTEGER;
    v_direction3_id INTEGER;
    v_direction4_id INTEGER;
    v_direction5_id INTEGER;
    v_status_in_progres INTEGER;
    v_status_formation INTEGER;
    v_status_initiation INTEGER;
    v_commercial_non_id INTEGER;
    v_public_id INTEGER;
BEGIN
    -- Получаем ID городов
    SELECT id INTO v_ulanude_id FROM localities WHERE name_ru = 'Улан-Удэ' LIMIT 1;
    SELECT id INTO v_severobaykalsk_id FROM localities WHERE name_ru = 'Северобайкальск' LIMIT 1;
    
    -- Получаем ID участников
    SELECT id INTO v_ivan_id FROM actors WHERE nickname = 'ivan_petrov' LIMIT 1;
    SELECT id INTO v_elena_id FROM actors WHERE nickname = 'elena_sidorova' LIMIT 1;
    SELECT id INTO v_maria_id FROM actors WHERE nickname = 'maria_volkova' LIMIT 1;
    SELECT id INTO v_lab_id FROM actors WHERE nickname = 'creative_lab' LIMIT 1;
    SELECT id INTO v_baykal_id FROM actors WHERE nickname = 'baykal_club' LIMIT 1;
    
    -- Получаем ID направлений с проверкой
    -- 1. Выставочное кураторство
    SELECT id INTO v_direction1_id FROM directions WHERE name = 'Выставочное кураторство' LIMIT 1;
    IF v_direction1_id IS NULL THEN
        -- Альтернатива: любое направление из Социального творчества
        SELECT id INTO v_direction1_id FROM directions WHERE category = 'Социальное творчество' LIMIT 1;
    END IF;
    
    -- 2. Драматический театр
    SELECT id INTO v_direction2_id FROM directions WHERE name = 'Драматический театр' LIMIT 1;
    IF v_direction2_id IS NULL THEN
        SELECT id INTO v_direction2_id FROM directions WHERE category = 'Сценическое искусство' LIMIT 1;
    END IF;
    
    -- 3. Муралы
    SELECT id INTO v_direction3_id FROM directions WHERE name = 'Муралы' LIMIT 1;
    IF v_direction3_id IS NULL THEN
        SELECT id INTO v_direction3_id FROM directions WHERE category = 'Социальное творчество' AND name LIKE '%улич%' LIMIT 1;
    END IF;
    
    -- 4. Цифровая живопись
    SELECT id INTO v_direction4_id FROM directions WHERE name = 'Цифровая живопись' LIMIT 1;
    IF v_direction4_id IS NULL THEN
        SELECT id INTO v_direction4_id FROM directions WHERE category = 'Изобразительное искусство' AND name LIKE '%цифр%' LIMIT 1;
    END IF;
    
    -- 5. Для экологического проекта - берем любое направление из Социальное творчество
    SELECT id INTO v_direction5_id FROM directions WHERE name = 'Социальное творчество' LIMIT 1;
    IF v_direction5_id IS NULL THEN
        SELECT id INTO v_direction5_id FROM directions WHERE category = 'Социальное творчество' LIMIT 1;
    END IF;
    
    -- Получаем ID статусов
    SELECT id INTO v_status_in_progres FROM project_statuses WHERE status = 'in_progres' LIMIT 1;
    SELECT id INTO v_status_formation FROM project_statuses WHERE status = 'formation' LIMIT 1;
    SELECT id INTO v_status_initiation FROM project_statuses WHERE status = 'initiation' LIMIT 1;
    
    -- Получаем ID типов
    SELECT id INTO v_commercial_non_id FROM commercial_types WHERE type = 'non-commercial' LIMIT 1;
    SELECT id INTO v_public_id FROM public_types WHERE type = 'public' LIMIT 1;
    
    -- Проверяем, что все ID найдены
    IF v_ulanude_id IS NULL THEN
        RAISE EXCEPTION 'Город Улан-Удэ не найден!';
    END IF;
    
    IF v_direction5_id IS NULL THEN
        RAISE EXCEPTION 'Не найдено подходящее направление для экологического проекта!';
    END IF;
    
    RAISE NOTICE 'Найденные направления:';
    RAISE NOTICE '  Направление 1 (Выставочное кураторство): %', v_direction1_id;
    RAISE NOTICE '  Направление 2 (Драматический театр): %', v_direction2_id;
    RAISE NOTICE '  Направление 3 (Муралы): %', v_direction3_id;
    RAISE NOTICE '  Направление 4 (Цифровая живопись): %', v_direction4_id;
    RAISE NOTICE '  Направление 5 (Экологический проект): %', v_direction5_id;
    
    -- Очищаем старые проекты
    DELETE FROM actors_projects WHERE project_id IN (SELECT id FROM projects WHERE title LIKE '%Вдохновение%' OR title LIKE '%Театр%' OR title LIKE '%Фестиваль%');
    DELETE FROM needs WHERE owner_id IN (SELECT id FROM projects WHERE title LIKE '%Вдохновение%' OR title LIKE '%Театр%' OR title LIKE '%Фестиваль%');
    DELETE FROM projects WHERE title LIKE '%Вдохновение%' OR title LIKE '%Театр%' OR title LIKE '%Фестиваль%' OR title LIKE '%Арт-Техно%' OR title LIKE '%Байкальское%';
    
    -- Проект 1: Культурный центр "Вдохновение"
    INSERT INTO projects (title, full_title, description, commercial_type_id, public_type_id, direction_id, locality_id, author_id, director_id, project_status_id, start_date, end_date, keywords)
    VALUES ('Культурный центр "Вдохновение"', 'Создание культурного центра для развития творческих инициатив', 'Проект направлен на создание современного культурного пространства, где молодежь сможет развивать свои творческие способности.', v_commercial_non_id, v_public_id, v_direction1_id, v_ulanude_id, v_ivan_id, v_ivan_id, v_status_in_progres, '2024-01-15', '2025-12-31', ARRAY['культура', 'искусство', 'молодежь']);
    
    -- Проект 2: Молодежный театр "Новый взгляд"
    INSERT INTO projects (title, full_title, description, commercial_type_id, public_type_id, direction_id, locality_id, author_id, director_id, project_status_id, start_date, end_date, keywords)
    VALUES ('Молодежный театр "Новый взгляд"', 'Создание молодежного театрального коллектива', 'Проект по созданию молодежного театра, который будет ставить современные пьесы.', v_commercial_non_id, v_public_id, v_direction2_id, v_ulanude_id, v_elena_id, v_elena_id, v_status_formation, '2024-03-01', '2025-06-30', ARRAY['театр', 'молодежь', 'актеры']);
    
    -- Проект 3: Фестиваль уличного искусства
    INSERT INTO projects (title, full_title, description, commercial_type_id, public_type_id, direction_id, locality_id, author_id, director_id, project_status_id, start_date, end_date, keywords)
    VALUES ('Фестиваль уличного искусства', 'Ежегодный фестиваль уличного искусства и граффити', 'Фестиваль соберет художников граффити со всей страны для создания арт-объектов.', v_commercial_non_id, v_public_id, v_direction3_id, v_ulanude_id, v_maria_id, v_maria_id, v_status_initiation, '2024-06-01', '2024-08-31', ARRAY['фестиваль', 'граффити', 'уличное искусство']);
    
    -- Проект 4: Цифровая мастерская "Арт-Техно"
    INSERT INTO projects (title, full_title, description, commercial_type_id, public_type_id, direction_id, locality_id, author_id, director_id, project_status_id, start_date, end_date, keywords)
    VALUES ('Цифровая мастерская "Арт-Техно"', 'Лаборатория цифрового искусства и технологий', 'Проект по созданию пространства для работы с цифровыми технологиями в искусстве: 3D-моделирование, цифровая живопись, VR/AR-арт.', v_commercial_non_id, v_public_id, v_direction4_id, v_ulanude_id, v_lab_id, v_lab_id, v_status_in_progres, '2024-02-01', '2025-05-31', ARRAY['цифровое искусство', '3D', 'VR']);
    
    -- Проект 5: Экологическая тропа "Байкальское кольцо"
    INSERT INTO projects (title, full_title, description, commercial_type_id, public_type_id, direction_id, locality_id, author_id, director_id, project_status_id, start_date, end_date, keywords)
    VALUES ('Экологическая тропа "Байкальское кольцо"', 'Создание экологической тропы на Байкале', 'Проект по созданию экологической тропы с информационными стендами, местами для отдыха и наблюдения за природой.', v_commercial_non_id, v_public_id, v_direction5_id, v_severobaykalsk_id, v_baykal_id, v_baykal_id, v_status_formation, '2024-05-01', '2024-10-31', ARRAY['экология', 'Байкал', 'туризм']);
    
    RAISE NOTICE 'Все 5 проектов успешно добавлены!';
END $$;