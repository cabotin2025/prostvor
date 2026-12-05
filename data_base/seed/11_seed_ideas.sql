-- ============================================
-- ФАЙЛ: 11_seed_ideas.sql
-- НАЗНАЧЕНИЕ: Тестовые данные для идей
-- ============================================

DO $$
DECLARE
    v_ivan_id INTEGER;
    v_elena_id INTEGER;
    v_maria_id INTEGER;
    v_lab_id INTEGER;
    v_baykal_id INTEGER;
    v_smit_id INTEGER;
    v_artem_id INTEGER;
    v_freeda_id INTEGER;
    v_mccartney_id INTEGER;
    v_brulloff_id INTEGER;
    v_minkult_id INTEGER;
    v_direction_music INTEGER;
    v_direction_theater INTEGER;
    v_direction_cinema INTEGER;
    v_direction_art INTEGER;
    v_direction_ecology INTEGER;
    v_direction_dance INTEGER;
    v_direction_literature INTEGER;
    v_direction_digital INTEGER;
    v_link_direction_id INTEGER;
    v_idea_entity_type_id INTEGER;
    v_direction_entity_type_id INTEGER;
    v_new_idea_id INTEGER;
    v_actor_type_person INTEGER;
    v_actor_type_community INTEGER;
    v_actor_type_organization INTEGER;
    v_commercial_non INTEGER;
    v_commercial_com INTEGER;
    v_public_open INTEGER;
    v_public_closed INTEGER;
BEGIN
    -- ============================================
    -- СОЗДАНИЕ ТИПОВ УЧАСТНИКОВ (если не существуют)
    -- ============================================
    -- Тип: Человек (person)
    SELECT id INTO v_actor_type_person FROM actor_types WHERE code = 'person' LIMIT 1;
    IF v_actor_type_person IS NULL THEN
        INSERT INTO actor_types (code, name, icon_link) 
        VALUES ('person', 'Человек', '/images/PersActor.svg') 
        RETURNING id INTO v_actor_type_person;
        RAISE NOTICE 'Создан тип участника: person (id: %)', v_actor_type_person;
    END IF;
    
    -- Тип: Сообщество (community)
    SELECT id INTO v_actor_type_community FROM actor_types WHERE code = 'community' LIMIT 1;
    IF v_actor_type_community IS NULL THEN
        INSERT INTO actor_types (code, name, icon_link) 
        VALUES ('community', 'Сообщество', '/images/CommActor.svg') 
        RETURNING id INTO v_actor_type_community;
        RAISE NOTICE 'Создан тип участника: community (id: %)', v_actor_type_community;
    END IF;
    
    -- Тип: Организация (organization)
    SELECT id INTO v_actor_type_organization FROM actor_types WHERE code = 'organization' LIMIT 1;
    IF v_actor_type_organization IS NULL THEN
        INSERT INTO actor_types (code, name, icon_link) 
        VALUES ('organization', 'Организация', '/images/OrgActor.svg') 
        RETURNING id INTO v_actor_type_organization;
        RAISE NOTICE 'Создан тип участника: organization (id: %)', v_actor_type_organization;
    END IF;
    
    -- ============================================
    -- СОЗДАНИЕ ТИПОВ КОММЕРЦИАЛИЗАЦИИ (если не существуют)
    -- ============================================
    -- Некоммерческий
    SELECT id INTO v_commercial_non FROM commercial_types WHERE type = 'non-commercial' LIMIT 1;
    IF v_commercial_non IS NULL THEN
        INSERT INTO commercial_types (type, description) 
        VALUES ('non-commercial', 'Некоммерческий - не предполагает получение прибыли') 
        RETURNING id INTO v_commercial_non;
        RAISE NOTICE 'Создан тип коммерциализации: non-commercial (id: %)', v_commercial_non;
    END IF;
    
    -- Коммерческий
    SELECT id INTO v_commercial_com FROM commercial_types WHERE type = 'commercial' LIMIT 1;
    IF v_commercial_com IS NULL THEN
        INSERT INTO commercial_types (type, description) 
        VALUES ('commercial', 'Коммерческий - предполагает получение прибыли') 
        RETURNING id INTO v_commercial_com;
        RAISE NOTICE 'Создан тип коммерциализации: commercial (id: %)', v_commercial_com;
    END IF;
    
    -- ============================================
    -- СОЗДАНИЕ ТИПОВ ПУБЛИЧНОСТИ (если не существуют)
    -- ============================================
    -- Открытая
    SELECT id INTO v_public_open FROM public_types WHERE type = 'public' LIMIT 1;
    IF v_public_open IS NULL THEN
        INSERT INTO public_types (type, description) 
        VALUES ('public', 'Публичное, доступное всем пользователям платформы') 
        RETURNING id INTO v_public_open;
        RAISE NOTICE 'Создан тип публичности: public (id: %)', v_public_open;
    END IF;
    
    -- Закрытая
    SELECT id INTO v_public_closed FROM public_types WHERE type = 'non-public' LIMIT 1;
    IF v_public_closed IS NULL THEN
        INSERT INTO public_types (type, description) 
        VALUES ('non-public', 'Непубличное, доступное только участникам/по приглашению') 
        RETURNING id INTO v_public_closed;
        RAISE NOTICE 'Создан тип публичности: non-public (id: %)', v_public_closed;
    END IF;
    
    -- ============================================
    -- ПОЛУЧАЕМ ID УЧАСТНИКОВ
    -- ============================================
    SELECT id INTO v_ivan_id FROM actors WHERE nickname = 'ivan_petrov' LIMIT 1;
    SELECT id INTO v_elena_id FROM actors WHERE nickname = 'elena_sidorova' LIMIT 1;
    SELECT id INTO v_maria_id FROM actors WHERE nickname = 'maria_volkova' LIMIT 1;
    SELECT id INTO v_lab_id FROM actors WHERE nickname = 'creative_lab' LIMIT 1;
    SELECT id INTO v_baykal_id FROM actors WHERE nickname = 'baykal_club' LIMIT 1;
    SELECT id INTO v_smit_id FROM actors WHERE nickname = 'smit' LIMIT 1;
    SELECT id INTO v_artem_id FROM actors WHERE nickname = 'artem' LIMIT 1;
    SELECT id INTO v_freeda_id FROM actors WHERE nickname = 'freeda' LIMIT 1;
    SELECT id INTO v_mccartney_id FROM actors WHERE nickname = 'mccartney' LIMIT 1;
    SELECT id INTO v_brulloff_id FROM actors WHERE nickname = 'brulloff' LIMIT 1;
    SELECT id INTO v_minkult_id FROM actors WHERE nickname = 'minkult' LIMIT 1;
    
    -- ============================================
    -- СОЗДАНИЕ НЕДОСТАЮЩИХ УЧАСТНИКОВ
    -- ============================================
    IF v_mccartney_id IS NULL THEN
        INSERT INTO actors (nickname, actor_type_id, color_frame, created_by) 
        VALUES ('mccartney', v_actor_type_person, '#A8E40A', 1) RETURNING id INTO v_mccartney_id;
        RAISE NOTICE 'Создан участник mccartney с ID: %', v_mccartney_id;
    END IF;
    
    IF v_brulloff_id IS NULL THEN
        INSERT INTO actors (nickname, actor_type_id, color_frame, created_by) 
        VALUES ('brulloff', v_actor_type_person, '#FF6B6B', 1) RETURNING id INTO v_brulloff_id;
        RAISE NOTICE 'Создан участник brulloff с ID: %', v_brulloff_id;
    END IF;
    
    IF v_elena_id IS NULL THEN
        INSERT INTO actors (nickname, actor_type_id, color_frame, created_by) 
        VALUES ('elena_sidorova', v_actor_type_person, '#4CAF50', 1) RETURNING id INTO v_elena_id;
        RAISE NOTICE 'Создан участник elena_sidorova с ID: %', v_elena_id;
    END IF;
    
    IF v_maria_id IS NULL THEN
        INSERT INTO actors (nickname, actor_type_id, color_frame, created_by) 
        VALUES ('maria_volkova', v_actor_type_person, '#FFC107', 1) RETURNING id INTO v_maria_id;
        RAISE NOTICE 'Создан участник maria_volkova с ID: %', v_maria_id;
    END IF;
    
    IF v_baykal_id IS NULL THEN
        INSERT INTO actors (nickname, actor_type_id, color_frame, created_by) 
        VALUES ('baykal_club', v_actor_type_community, '#2196F3', 1) RETURNING id INTO v_baykal_id;
        RAISE NOTICE 'Создан участник baykal_club с ID: %', v_baykal_id;
    END IF;
    
    IF v_smit_id IS NULL THEN
        INSERT INTO actors (nickname, actor_type_id, color_frame, created_by) 
        VALUES ('smit', v_actor_type_person, '#9C27B0', 1) RETURNING id INTO v_smit_id;
        RAISE NOTICE 'Создан участник smit с ID: %', v_smit_id;
    END IF;
    
    IF v_artem_id IS NULL THEN
        INSERT INTO actors (nickname, actor_type_id, color_frame, created_by) 
        VALUES ('artem', v_actor_type_person, '#00BCD4', 1) RETURNING id INTO v_artem_id;
        RAISE NOTICE 'Создан участник artem с ID: %', v_artem_id;
    END IF;
    
    IF v_freeda_id IS NULL THEN
        INSERT INTO actors (nickname, actor_type_id, color_frame, created_by) 
        VALUES ('freeda', v_actor_type_person, '#FF9800', 1) RETURNING id INTO v_freeda_id;
        RAISE NOTICE 'Создан участник freeda с ID: %', v_freeda_id;
    END IF;
    
    IF v_lab_id IS NULL THEN
        INSERT INTO actors (nickname, actor_type_id, color_frame, created_by) 
        VALUES ('creative_lab', v_actor_type_organization, '#E91E63', 1) RETURNING id INTO v_lab_id;
        RAISE NOTICE 'Создан участник creative_lab с ID: %', v_lab_id;
    END IF;
    
    IF v_minkult_id IS NULL THEN
        INSERT INTO actors (nickname, actor_type_id, color_frame, created_by) 
        VALUES ('minkult', v_actor_type_organization, '#3F51B5', 1) RETURNING id INTO v_minkult_id;
        RAISE NOTICE 'Создан участник minkult с ID: %', v_minkult_id;
    END IF;
    
    IF v_ivan_id IS NULL THEN
        INSERT INTO actors (nickname, actor_type_id, color_frame, created_by) 
        VALUES ('ivan_petrov', v_actor_type_person, '#8BC34A', 1) RETURNING id INTO v_ivan_id;
        RAISE NOTICE 'Создан участник ivan_petrov с ID: %', v_ivan_id;
    END IF;
    
    -- ============================================
    -- ПОЛУЧАЕМ ID НАПРАВЛЕНИЙ
    -- ============================================
    SELECT id INTO v_direction_music FROM directions WHERE name = 'Музыка' LIMIT 1;
    SELECT id INTO v_direction_theater FROM directions WHERE name = 'Театр' LIMIT 1;
    SELECT id INTO v_direction_cinema FROM directions WHERE name = 'Кинематограф' LIMIT 1;
    SELECT id INTO v_direction_art FROM directions WHERE name = 'Изобразительное искусство' LIMIT 1;
    SELECT id INTO v_direction_ecology FROM directions WHERE name = 'Экология' LIMIT 1;
    SELECT id INTO v_direction_dance FROM directions WHERE name = 'Хореография' LIMIT 1;
    SELECT id INTO v_direction_literature FROM directions WHERE name = 'Литература' LIMIT 1;
    SELECT id INTO v_direction_digital FROM directions WHERE name = 'Цифровое искусство' LIMIT 1;
    
    -- Если направления не найдены, создаем базовые
    IF v_direction_music IS NULL THEN
        INSERT INTO directions (category, name) VALUES ('Искусство', 'Музыка') RETURNING id INTO v_direction_music;
        RAISE NOTICE 'Создано направление: Музыка (id: %)', v_direction_music;
    END IF;
    
    IF v_direction_theater IS NULL THEN
        INSERT INTO directions (category, name) VALUES ('Искусство', 'Театр') RETURNING id INTO v_direction_theater;
        RAISE NOTICE 'Создано направление: Театр (id: %)', v_direction_theater;
    END IF;
    
    IF v_direction_cinema IS NULL THEN
        INSERT INTO directions (category, name) VALUES ('Искусство', 'Кинематограф') RETURNING id INTO v_direction_cinema;
        RAISE NOTICE 'Создано направление: Кинематограф (id: %)', v_direction_cinema;
    END IF;
    
    IF v_direction_art IS NULL THEN
        INSERT INTO directions (category, name) VALUES ('Искусство', 'Изобразительное искусство') RETURNING id INTO v_direction_art;
        RAISE NOTICE 'Создано направление: Изобразительное искусство (id: %)', v_direction_art;
    END IF;
    
    IF v_direction_ecology IS NULL THEN
        INSERT INTO directions (category, name) VALUES ('Общество', 'Экология') RETURNING id INTO v_direction_ecology;
        RAISE NOTICE 'Создано направление: Экология (id: %)', v_direction_ecology;
    END IF;
    
    IF v_direction_dance IS NULL THEN
        INSERT INTO directions (category, name) VALUES ('Искусство', 'Хореография') RETURNING id INTO v_direction_dance;
        RAISE NOTICE 'Создано направление: Хореография (id: %)', v_direction_dance;
    END IF;
    
    IF v_direction_literature IS NULL THEN
        INSERT INTO directions (category, name) VALUES ('Искусство', 'Литература') RETURNING id INTO v_direction_literature;
        RAISE NOTICE 'Создано направление: Литература (id: %)', v_direction_literature;
    END IF;
    
    IF v_direction_digital IS NULL THEN
        INSERT INTO directions (category, name) VALUES ('Искусство', 'Цифровое искусство') RETURNING id INTO v_direction_digital;
        RAISE NOTICE 'Создано направление: Цифровое искусство (id: %)', v_direction_digital;
    END IF;
    
    -- ============================================
    -- ПОЛУЧАЕМ ID ТИПОВ СВЯЗЕЙ
    -- ============================================
    SELECT id INTO v_link_direction_id FROM link_types WHERE code = 'direction' LIMIT 1;
    SELECT id INTO v_idea_entity_type_id FROM entity_types WHERE code = 'idea' LIMIT 1;
    SELECT id INTO v_direction_entity_type_id FROM entity_types WHERE code = 'direction' LIMIT 1;
    
    -- Если типы связей не существуют, создаем
    IF v_link_direction_id IS NULL THEN
        INSERT INTO link_types (code, name_ru, name_en, allows_metadata) 
        VALUES ('direction', 'Направление', 'Direction', FALSE) RETURNING id INTO v_link_direction_id;
        RAISE NOTICE 'Создан тип связи: direction (id: %)', v_link_direction_id;
    END IF;
    
    IF v_idea_entity_type_id IS NULL THEN
        INSERT INTO entity_types (code, table_name, description) 
        VALUES ('idea', 'ideas', 'Идеи') RETURNING id INTO v_idea_entity_type_id;
        RAISE NOTICE 'Создан тип сущности: idea (id: %)', v_idea_entity_type_id;
    END IF;
    
    IF v_direction_entity_type_id IS NULL THEN
        INSERT INTO entity_types (code, table_name, description) 
        VALUES ('direction', 'directions', 'Творческие направления') RETURNING id INTO v_direction_entity_type_id;
        RAISE NOTICE 'Создан тип сущности: direction (id: %)', v_direction_entity_type_id;
    END IF;
    
    -- ============================================
    -- ИДЕЯ 1: Фестиваль уличной музыки "Звуки города" (некоммерческая, открытая)
    -- ============================================
    INSERT INTO ideas (
        title, open_part, closed_part, detail_description,
        commercial_type_id, public_type_id, keywords,
        author_id, created_by, updated_by, created_at
    ) VALUES (
        'Фестиваль уличной музыки "Звуки города"',
        'Проведение ежегодного фестиваля уличных музыкантов на центральных площадях города. Участники: профессиональные и начинающие музыканты, уличные артисты.',
        'Организационные вопросы: согласование с администрацией города, обеспечение звукового оборудования, привлечение спонсоров.',
        'Детальный план фестиваля включает: 3 сцены на разных площадках, мастер-классы от известных музыкантов, конкурс молодых исполнителей с призовым фондом 100 000 руб. Запланирована онлайн-трансляция на городском портале.',
        v_commercial_non, v_public_open, ARRAY['музыка', 'фестиваль', 'уличная культура', 'концерт'],
        v_mccartney_id, v_mccartney_id, v_mccartney_id, '2024-01-15 10:30:00'
    ) RETURNING id INTO v_new_idea_id;
    
    -- Связь с направлением
    INSERT INTO entity_links (
        link_type_id, source_entity_type_id, source_entity_id,
        target_entity_type_id, target_entity_id, created_by
    ) VALUES (
        v_link_direction_id, v_idea_entity_type_id, v_new_idea_id,
        v_direction_entity_type_id, v_direction_music, v_mccartney_id
    );
    
    -- ============================================
    -- ИДЕЯ 2: Молодежный театр "Новый взгляд" (некоммерческая, открытая)
    -- ============================================
    INSERT INTO ideas (
        title, open_part, closed_part, detail_description,
        commercial_type_id, public_type_id, keywords,
        author_id, created_by, updated_by, created_at
    ) VALUES (
        'Молодежный театр "Новый взгляд"',
        'Создание молодежного театрального коллектива для постановки современных пьес. Проведение ежемесячных показов для жителей города.',
        'Поиск помещения для репетиций, закупка оборудования, подготовка актерской труппы из 15 человек.',
        'Планируется создание полноценного театра с собственным репертуаром. Первая постановка - "Сны о будущем" по современной драматургии. Запланированы гастроли по городам Бурятии.',
        v_commercial_non, v_public_open, ARRAY['театр', 'молодежь', 'драма', 'постановка'],
        v_elena_id, v_elena_id, v_elena_id, '2024-01-20 14:00:00'
    ) RETURNING id INTO v_new_idea_id;
    
    INSERT INTO entity_links (
        link_type_id, source_entity_type_id, source_entity_id,
        target_entity_type_id, target_entity_id, created_by
    ) VALUES (
        v_link_direction_id, v_idea_entity_type_id, v_new_idea_id,
        v_direction_entity_type_id, v_direction_theater, v_elena_id
    );
    
    -- ============================================
    -- ИДЕЯ 3: Документальный фильм "Степные напевы" (коммерческая, открытая)
    -- ============================================
    INSERT INTO ideas (
        title, open_part, closed_part, detail_description,
        commercial_type_id, public_type_id, keywords,
        author_id, created_by, updated_by, created_at
    ) VALUES (
        'Документальный фильм "Степные напевы"',
        'Съемка документального фильма о традиционной музыке народов Бурятии. Сбор и сохранение уникальных музыкальных записей.',
        'Экспедиции в отдаленные районы, работа с этнографами, подготовка музыкальных архивов.',
        'В рамках проекта планируется записать интервью с 20 народными исполнителями, создать архив из 50 уникальных песен. Фильм будет представлен на кинофестивалях и передан в этнографический музей.',
        v_commercial_com, v_public_open, ARRAY['кино', 'документалистика', 'музыка', 'этнография'],
        v_brulloff_id, v_brulloff_id, v_brulloff_id, '2024-02-01 09:15:00'
    ) RETURNING id INTO v_new_idea_id;
    
    INSERT INTO entity_links (
        link_type_id, source_entity_type_id, source_entity_id,
        target_entity_type_id, target_entity_id, created_by
    ) VALUES (
        v_link_direction_id, v_idea_entity_type_id, v_new_idea_id,
        v_direction_entity_type_id, v_direction_cinema, v_brulloff_id
    );
    
    -- ============================================
    -- ИДЕЯ 4: Арт-резиденция "Краски Байкала" (некоммерческая, открытая)
    -- ============================================
    INSERT INTO ideas (
        title, open_part, closed_part, detail_description,
        commercial_type_id, public_type_id, keywords,
        author_id, created_by, updated_by, created_at
    ) VALUES (
        'Арт-резиденция "Краски Байкала"',
        'Создание творческой резиденции для художников на побережье Байкала. Проведение летних пленэров и выставок.',
        'Поиск помещений, организация проживания художников, закупка материалов, проведение мастер-классов.',
        'Планируется создать постоянную базу для художников со всей России. Ежегодно проводить 3 смены по 10 художников. Финальная выставка в Национальном музее Бурятии.',
        v_commercial_non, v_public_open, ARRAY['живопись', 'Байкал', 'резиденция', 'искусство'],
        v_maria_id, v_maria_id, v_maria_id, '2024-02-10 11:20:00'
    ) RETURNING id INTO v_new_idea_id;
    
    INSERT INTO entity_links (
        link_type_id, source_entity_type_id, source_entity_id,
        target_entity_type_id, target_entity_id, created_by
    ) VALUES (
        v_link_direction_id, v_idea_entity_type_id, v_new_idea_id,
        v_direction_entity_type_id, v_direction_art, v_maria_id
    );
    
    -- ============================================
    -- ИДЕЯ 5: Экологическая тропа "Байкальское кольцо" (некоммерческая, открытая)
    -- ============================================
    INSERT INTO ideas (
        title, open_part, closed_part, detail_description,
        commercial_type_id, public_type_id, keywords,
        author_id, created_by, updated_by, created_at
    ) VALUES (
        'Экологическая тропа "Байкальское кольцо"',
        'Создание экологической тропы с информационными стендами, местами для отдыха и наблюдения за природой на побережье Байкала.',
        'Проектирование маршрута, согласование с природоохранными органами, установка навигационных указателей, создание информационных материалов.',
        'Маршрут протяженностью 15 км включает 5 смотровых площадок, 3 информационных центра, места для пикников. Планируется привлечение волонтеров для поддержания порядка.',
        v_commercial_non, v_public_open, ARRAY['экология', 'Байкал', 'туризм', 'тропа'],
        v_baykal_id, v_baykal_id, v_baykal_id, '2024-02-15 08:45:00'
    ) RETURNING id INTO v_new_idea_id;
    
    INSERT INTO entity_links (
        link_type_id, source_entity_type_id, source_entity_id,
        target_entity_type_id, target_entity_id, created_by
    ) VALUES (
        v_link_direction_id, v_idea_entity_type_id, v_new_idea_id,
        v_direction_entity_type_id, v_direction_ecology, v_baykal_id
    );
    
    -- ============================================
    -- ИДЕЯ 6: Международный фестиваль танца "Степной ветер" (коммерческая, открытая)
    -- ============================================
    INSERT INTO ideas (
        title, open_part, closed_part, detail_description,
        commercial_type_id, public_type_id, keywords,
        author_id, created_by, updated_by, created_at
    ) VALUES (
        'Международный фестиваль танца "Степной ветер"',
        'Проведение фестиваля народного и современного танца с участием коллективов из России, Монголии, Китая.',
        'Организация конкурсной программы, приглашение жюри, обеспечение проживания участников, проведение мастер-классов.',
        'Фестиваль включает: конкурсную программу, гала-концерт, мастер-классы от ведущих хореографов. Планируется участие 20 коллективов, гран-при 200 000 руб.',
        v_commercial_com, v_public_open, ARRAY['танец', 'фестиваль', 'хореография', 'культура'],
        v_freeda_id, v_freeda_id, v_freeda_id, '2024-03-01 12:00:00'
    ) RETURNING id INTO v_new_idea_id;
    
    INSERT INTO entity_links (
        link_type_id, source_entity_type_id, source_entity_id,
        target_entity_type_id, target_entity_id, created_by
    ) VALUES (
        v_link_direction_id, v_idea_entity_type_id, v_new_idea_id,
        v_direction_entity_type_id, v_direction_dance, v_freeda_id
    );
    
    -- ============================================
    -- ИДЕЯ 7: Литературный конкурс "Слово о родном крае" (некоммерческая, закрытая)
    -- ============================================
    INSERT INTO ideas (
        title, open_part, closed_part, detail_description,
        commercial_type_id, public_type_id, keywords,
        author_id, created_by, updated_by, created_at
    ) VALUES (
        'Литературный конкурс "Слово о родном крае"',
        'Конкурс на лучшее литературное произведение о Бурятии. Номинации: проза, поэзия, публицистика. Возрастные категории: дети, молодежь, взрослые.',
        'Формирование жюри из известных писателей, подготовка сборника лучших произведений, проведение итогового вечера.',
        'Победители получают дипломы и публикацию в сборнике. Лучшие произведения будут опубликованы в региональных изданиях. Запланирован литературный вечер с участием авторов.',
        v_commercial_non, v_public_closed, ARRAY['литература', 'конкурс', 'поэзия', 'проза'],
        v_smit_id, v_smit_id, v_smit_id, '2024-03-10 15:30:00'
    ) RETURNING id INTO v_new_idea_id;
    
    INSERT INTO entity_links (
        link_type_id, source_entity_type_id, source_entity_id,
        target_entity_type_id, target_entity_id, created_by
    ) VALUES (
        v_link_direction_id, v_idea_entity_type_id, v_new_idea_id,
        v_direction_entity_type_id, v_direction_literature, v_smit_id
    );
    
    -- ============================================
    -- ИДЕЯ 8: Лаборатория цифрового искусства "Арт-Техно" (коммерческая, открытая)
    -- ============================================
    INSERT INTO ideas (
        title, open_part, closed_part, detail_description,
        commercial_type_id, public_type_id, keywords,
        author_id, created_by, updated_by, created_at
    ) VALUES (
        'Лаборатория цифрового искусства "Арт-Техно"',
        'Создание пространства для работы с цифровыми технологиями в искусстве: 3D-моделирование, цифровая живопись, VR/AR-арт.',
        'Закупка оборудования: компьютеры, графические планшеты, VR-шлемы, 3D-принтеры. Проведение курсов и мастер-классов.',
        'Проект включает: оборудование лаборатории на 10 рабочих мест, проведение 4 образовательных курсов в год, организацию ежегодной выставки цифрового искусства.',
        v_commercial_com, v_public_open, ARRAY['цифровое искусство', 'VR', '3D', 'технологии'],
        v_lab_id, v_lab_id, v_lab_id, '2024-03-20 10:00:00'
    ) RETURNING id INTO v_new_idea_id;
    
    INSERT INTO entity_links (
        link_type_id, source_entity_type_id, source_entity_id,
        target_entity_type_id, target_entity_id, created_by
    ) VALUES (
        v_link_direction_id, v_idea_entity_type_id, v_new_idea_id,
        v_direction_entity_type_id, v_direction_digital, v_lab_id
    );
    
    -- ============================================
    -- ИДЕЯ 9: Кинофестиваль "Байкальский экран" (коммерческая, открытая)
    -- ============================================
    INSERT INTO ideas (
        title, open_part, closed_part, detail_description,
        commercial_type_id, public_type_id, keywords,
        author_id, created_by, updated_by, created_at
    ) VALUES (
        'Кинофестиваль "Байкальский экран"',
        'Ежегодный фестиваль короткометражного кино. Конкурсные показы, мастер-классы, встречи с режиссерами.',
        'Формирование программы, приглашение кинокритиков, организация кинопоказов на открытых площадках.',
        'Фестиваль включает: конкурс короткометражных фильмов, внеконкурсную программу, детский кинозал, образовательные мастер-классы. Гран-при 150 000 руб.',
        v_commercial_com, v_public_open, ARRAY['кино', 'фестиваль', 'короткий метр', 'кинематограф'],
        v_artem_id, v_artem_id, v_artem_id, '2024-04-01 14:00:00'
    ) RETURNING id INTO v_new_idea_id;
    
    INSERT INTO entity_links (
        link_type_id, source_entity_type_id, source_entity_id,
        target_entity_type_id, target_entity_id, created_by
    ) VALUES (
        v_link_direction_id, v_idea_entity_type_id, v_new_idea_id,
        v_direction_entity_type_id, v_direction_cinema, v_artem_id
    );
    
    -- ============================================
    -- ИДЕЯ 10: Мастерская народных ремесел "Умельцы" (некоммерческая, открытая)
    -- ============================================
    INSERT INTO ideas (
        title, open_part, closed_part, detail_description,
        commercial_type_id, public_type_id, keywords,
        author_id, created_by, updated_by, created_at
    ) VALUES (
        'Мастерская народных ремесел "Умельцы"',
        'Создание мастерской по возрождению народных ремесел: керамика, резьба по дереву, войлоковаляние, шитье национальных костюмов.',
        'Закупка материалов и оборудования, приглашение мастеров, проведение курсов, организация выставок.',
        'Проект включает: оборудование 4 мастерских, проведение ежемесячных мастер-классов, создание постоянной выставки изделий, организацию ежегодной ярмарки.',
        v_commercial_non, v_public_open, ARRAY['ремесла', 'керамика', 'дерево', 'традиции'],
        v_minkult_id, v_minkult_id, v_minkult_id, '2024-04-10 11:00:00'
    ) RETURNING id INTO v_new_idea_id;
    
    INSERT INTO entity_links (
        link_type_id, source_entity_type_id, source_entity_id,
        target_entity_type_id, target_entity_id, created_by
    ) VALUES (
        v_link_direction_id, v_idea_entity_type_id, v_new_idea_id,
        v_direction_entity_type_id, v_direction_art, v_minkult_id
    );
    
    RAISE NOTICE '✅ Тестовые идеи добавлены: 10 идей';
END $$;