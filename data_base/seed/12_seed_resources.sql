-- ============================================
-- ФАЙЛ: 12_seed_resources.sql
-- НАЗНАЧЕНИЕ: Тестовые данные для ресурсов
-- ============================================

DO $$
DECLARE
    v_ulanude_id INTEGER;
    v_severobaykalsk_id INTEGER;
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
    v_mat_type_music INTEGER;
    v_mat_type_kitchen INTEGER;
    v_fin_type_grant INTEGER;
    v_fin_type_scholarship INTEGER;
    v_venue_type_stage INTEGER;
    v_venue_type_restaurant INTEGER;
    v_venue_type_billiard INTEGER;
    v_funding_source_federal INTEGER;
    v_funding_source_regional INTEGER;
    v_currency_rub INTEGER;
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
    SELECT id INTO v_smit_id FROM actors WHERE nickname = 'smit' LIMIT 1;
    SELECT id INTO v_artem_id FROM actors WHERE nickname = 'artem' LIMIT 1;
    SELECT id INTO v_freeda_id FROM actors WHERE nickname = 'freeda' LIMIT 1;
    SELECT id INTO v_mccartney_id FROM actors WHERE nickname = 'mccartney' LIMIT 1;
    SELECT id INTO v_brulloff_id FROM actors WHERE nickname = 'brulloff' LIMIT 1;
    SELECT id INTO v_minkult_id FROM actors WHERE nickname = 'minkult' LIMIT 1;
    
    -- Получаем ID типов материальных ресурсов
    SELECT id INTO v_mat_type_music FROM matresource_types WHERE category = 'Музыкальные инструменты' LIMIT 1;
    IF v_mat_type_music IS NULL THEN
        INSERT INTO matresource_types (category, sub_category, type) 
        VALUES ('Музыкальные инструменты', 'Струнные', 'Гитары') 
        RETURNING id INTO v_mat_type_music;
    END IF;
    
    SELECT id INTO v_mat_type_kitchen FROM matresource_types WHERE category = 'Посуда' LIMIT 1;
    IF v_mat_type_kitchen IS NULL THEN
        INSERT INTO matresource_types (category, sub_category, type) 
        VALUES ('Посуда', 'Кофейные сервизы', 'Столовая') 
        RETURNING id INTO v_mat_type_kitchen;
    END IF;
    
    -- Получаем ID типов финансовых ресурсов
    SELECT id INTO v_fin_type_grant FROM finresource_types WHERE type = 'Грант' LIMIT 1;
    IF v_fin_type_grant IS NULL THEN
        INSERT INTO finresource_types (type, description) 
        VALUES ('Грант', 'Безвозмездная субсидия на реализацию проекта') 
        RETURNING id INTO v_fin_type_grant;
    END IF;
    
    SELECT id INTO v_fin_type_scholarship FROM finresource_types WHERE type = 'Стипендия' LIMIT 1;
    IF v_fin_type_scholarship IS NULL THEN
        INSERT INTO finresource_types (type, description) 
        VALUES ('Стипендия', 'Ежемесячная выплата') 
        RETURNING id INTO v_fin_type_scholarship;
    END IF;
    
    -- Получаем ID типов локаций
    SELECT id INTO v_venue_type_stage FROM venue_types WHERE type = 'Сцены' LIMIT 1;
    IF v_venue_type_stage IS NULL THEN
        INSERT INTO venue_types (type, description) 
        VALUES ('Сцены', 'Театральные и концертные сцены') 
        RETURNING id INTO v_venue_type_stage;
    END IF;
    
    SELECT id INTO v_venue_type_restaurant FROM venue_types WHERE type = 'Помещение' LIMIT 1;
    IF v_venue_type_restaurant IS NULL THEN
        INSERT INTO venue_types (type, description) 
        VALUES ('Помещение', 'Рестораны, кафе, банкетные залы') 
        RETURNING id INTO v_venue_type_restaurant;
    END IF;
    
    SELECT id INTO v_venue_type_billiard FROM venue_types WHERE type = 'Бильярдный зал' LIMIT 1;
    IF v_venue_type_billiard IS NULL THEN
        INSERT INTO venue_types (type, description) 
        VALUES ('Бильярдный зал', 'Залы для игры в бильярд') 
        RETURNING id INTO v_venue_type_billiard;
    END IF;
    
    -- Получаем ID источников финансирования
    SELECT id INTO v_funding_source_federal FROM funding_sources WHERE code = 'federal' LIMIT 1;
    IF v_funding_source_federal IS NULL THEN
        INSERT INTO funding_sources (code, name_ru, name_en) 
        VALUES ('federal', 'Федеральный бюджет', 'Federal budget') 
        RETURNING id INTO v_funding_source_federal;
    END IF;
    
    SELECT id INTO v_funding_source_regional FROM funding_sources WHERE code = 'regional' LIMIT 1;
    IF v_funding_source_regional IS NULL THEN
        INSERT INTO funding_sources (code, name_ru, name_en) 
        VALUES ('regional', 'Региональный бюджет', 'Regional budget') 
        RETURNING id INTO v_funding_source_regional;
    END IF;
    
    -- Получаем ID валюты RUB
    SELECT id INTO v_currency_rub FROM currency WHERE code = 'RUB' LIMIT 1;
    IF v_currency_rub IS NULL THEN
        INSERT INTO currency (code, name, symbol) 
        VALUES ('RUB', 'Российский рубль', '₽') 
        RETURNING id INTO v_currency_rub;
    END IF;
    
    -- ============================================
    -- МАТЕРИАЛЬНЫЕ РЕСУРСЫ
    -- ============================================
    
    -- 1. Электроакустическая гитара
    INSERT INTO matresources (
        title, description, matresource_type_id, locality_id, 
        quantity, unit, status, keywords, created_by
    ) VALUES (
        'Электроакустическая гитара YAMAHA FSX315C',
        'Электроакустическая гитара YAMAHA FSX315C c однополосным активным предусилителем и датчиком, основанная на технологии A.R.T.(Acoustic Resonance Transducer)…',
        v_mat_type_music, v_ulanude_id,
        1, 'шт.', 'available', ARRAY['гитара', 'музыка', 'инструмент'], v_mccartney_id
    );
    
    -- 2. Баян цифровой
    INSERT INTO matresources (
        title, description, matresource_type_id, locality_id,
        quantity, unit, status, keywords, created_by
    ) VALUES (
        'Баян цифровой ROLAND FR-8XBD',
        'Баян цифровой ROLAND FR-8XBD. 180 тембров оркестровых инструментов, перкуссии и электроорган Virtual Tone Wheel…',
        v_mat_type_music, v_ulanude_id,
        1, 'шт.', 'available', ARRAY['баян', 'музыка', 'цифровой'], v_brulloff_id
    );
    
    -- 3. Усилитель интегральный
    INSERT INTO matresources (
        title, description, matresource_type_id, locality_id,
        quantity, unit, status, keywords, created_by
    ) VALUES (
        'Усилитель интегральный Denon PMA-720AE',
        'Усилитель интегральный Denon PMA-720AE. Мощность 85 Вт (на канал), отношение сигнал/шум 107 дБ.',
        v_mat_type_music, v_ulanude_id,
        1, 'шт.', 'available', ARRAY['усилитель', 'звук', 'аудио'], v_smit_id
    );
    
    -- 4. Кофейный сервиз
    INSERT INTO matresources (
        title, description, matresource_type_id, locality_id,
        quantity, unit, status, keywords, created_by
    ) VALUES (
        'Кофейный сервиз "Рублевка"',
        'Кофейный сервиз на 6 персон 15 предметов "Рублевка"',
        v_mat_type_kitchen, v_ulanude_id,
        2, 'набора', 'available', ARRAY['посуда', 'кофе', 'сервиз'], v_elena_id
    );
    
    -- ============================================
    -- ФИНАНСОВЫЕ РЕСУРСЫ (С ГЕОДАННЫМИ)
    -- ============================================
    
    -- 1. Грант на культурный проект
    INSERT INTO finresources (
        title, description, amount, finresource_type_id, funding_source_id,
        locality_id, geom, conditions, currency_id, keywords, created_by
    ) VALUES (
        'Грант на культурный проект',
        'Предоставляется для создания творческого проекта, возрождающего народные традиции русского зодчества.',
        100000, v_fin_type_grant, v_funding_source_federal,
        v_ulanude_id, ST_SetSRID(ST_MakePoint(107.6063, 51.8333), 4326),
        'Средства можно использовать только для приобретения материалов и оборудования.', 
        v_currency_rub, ARRAY['грант', 'культура', 'Улан-Удэ', 'Бурятия'], v_smit_id
    );
    
    -- 2. Стипендия для деятелей искусства
    INSERT INTO finresources (
        title, description, amount, finresource_type_id, funding_source_id,
        locality_id, geom, conditions, currency_id, keywords, created_by
    ) VALUES (
        'Стипендия для деятелей искусства',
        'Предоставляется для создания творческого проекта в направлении театра пластики и пантомимы.',
        15000, v_fin_type_scholarship, v_funding_source_regional,
        v_ulanude_id, ST_SetSRID(ST_MakePoint(107.6063, 51.8333), 4326),
        'Средства можно использовать только для приобретения грима или ткани для костюмов.',
        v_currency_rub, ARRAY['стипендия', 'театр', 'Улан-Удэ'], v_minkult_id
    );
    
    -- 3. Грант на экологический проект
    INSERT INTO finresources (
        title, description, amount, finresource_type_id, funding_source_id,
        locality_id, geom, conditions, currency_id, keywords, created_by
    ) VALUES (
        'Грант на экологический проект',
        'Предоставляется для создания экологической тропы и развития экологического туризма на Байкале.',
        50000, v_fin_type_grant, v_funding_source_regional,
        v_severobaykalsk_id, ST_SetSRID(ST_MakePoint(109.3167, 55.6333), 4326),
        'Средства можно использовать только на оборудование тропы и информационные стенды.',
        v_currency_rub, ARRAY['грант', 'экология', 'Байкал', 'Северобайкальск'], v_baykal_id
    );
    
    -- ============================================
    -- ЛОКАЦИИ
    -- ============================================
    
    -- 1. Сцена Молодежного театра
    INSERT INTO venues (
        title, full_title, description, venue_type_id, locality_id,
        address, capacity, area_sqm, geom, created_by
    ) VALUES (
        'Сцена Молодежного театра',
        'Сцена Молодежного Художественного Театра',
        'Сцена Молодежного Художественного Театра относится к камерному типу. Зрительный зал имеет 60 посадочных мест.',
        v_venue_type_stage, v_ulanude_id,
        'ул. Димитрова, 2',
        60, 120, ST_SetSRID(ST_MakePoint(107.5919, 51.8301), 4326), v_artem_id
    );
    
    -- 2. Ресторан "Ковбой"
    INSERT INTO venues (
        title, full_title, description, venue_type_id, locality_id,
        address, capacity, area_sqm, geom, created_by
    ) VALUES (
        'Ресторан "КОВБОЙ"',
        'Ресторан "Ковбой" в ТРЦ "Мега Титан"',
        'Ресторан «Ковбой» в Улан-Удэ расположен на первом этаже торгово-развлекательного комплекса «Мега Титан». Зал ресторана имеет 150 посадочных мест.',
        v_venue_type_restaurant, v_ulanude_id,
        'ул. Ботаническая, 7а',
        150, 350, ST_SetSRID(ST_MakePoint(107.5850, 51.8360), 4326), v_freeda_id
    );
    
    -- 3. Бильярдный зал ресторана "Ковбой"
    INSERT INTO venues (
        title, full_title, description, venue_type_id, locality_id,
        address, capacity, area_sqm, geom, created_by
    ) VALUES (
        'Бильярдный зал ресторана "КОВБОЙ"',
        'Профессиональный бильярдный зал',
        'Профессиональный бильярдный зал представительского класса. 10 профессиональных 12-тифутовых столов для русского бильярда и 2 первоклассных стола для американского пула. Также есть 2 VIP-кабинки, рассчитанные на 4 и 12 человек с отдельными бильярдными столами.',
        v_venue_type_billiard, v_ulanude_id,
        'ул. Ботаническая, 7а, 2 этаж',
        80, 250, ST_SetSRID(ST_MakePoint(107.5850, 51.8360), 4326), v_freeda_id
    );
    
    RAISE NOTICE '✅ Тестовые ресурсы добавлены: материальных - 4, финансовых - 3, локаций - 3';
END $$;