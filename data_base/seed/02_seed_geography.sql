-- ============================================
-- ФАЙЛ: 02_seed_geography.sql (ФИНАЛЬНАЯ ВЕРСИЯ 2)
-- НАЗНАЧЕНИЕ: Географические данные с координатами
-- ============================================

-- Очистка таблиц
TRUNCATE TABLE countries CASCADE;
TRUNCATE TABLE regions CASCADE;
TRUNCATE TABLE districts CASCADE;
TRUNCATE TABLE localities CASCADE;

-- ============================================
-- СТРАНЫ
-- ============================================
INSERT INTO countries (name_ru, name_en, population, subregion, region, capital, currency_id, phone_code, internet_tld, flag_emoji) VALUES
('Россия', 'Russia', 146150000, 'Восточная Европа', 'Европа', 'Москва', (SELECT id FROM currency WHERE code = 'RUB'), '+7', '.ru', '🇷🇺'),
('США', 'United States', 331900000, 'Северная Америка', 'Америка', 'Вашингтон', (SELECT id FROM currency WHERE code = 'USD'), '+1', '.us', '🇺🇸'),
('Китай', 'China', 1412000000, 'Восточная Азия', 'Азия', 'Пекин', (SELECT id FROM currency WHERE code = 'CNY'), '+86', '.cn', '🇨🇳'),
('Германия', 'Germany', 83200000, 'Западная Европа', 'Европа', 'Берлин', (SELECT id FROM currency WHERE code = 'EUR'), '+49', '.de', '🇩🇪'),
('Франция', 'France', 67390000, 'Западная Европа', 'Европа', 'Париж', (SELECT id FROM currency WHERE code = 'EUR'), '+33', '.fr', '🇫🇷'),
('Великобритания', 'United Kingdom', 67220000, 'Северная Европа', 'Европа', 'Лондон', (SELECT id FROM currency WHERE code = 'GBP'), '+44', '.uk', '🇬🇧'),
('Япония', 'Japan', 125800000, 'Восточная Азия', 'Азия', 'Токио', (SELECT id FROM currency WHERE code = 'JPY'), '+81', '.jp', '🇯🇵'),
('Беларусь', 'Belarus', 9390000, 'Восточная Европа', 'Европа', 'Минск', (SELECT id FROM currency WHERE code = 'RUB'), '+375', '.by', '🇧🇾'),
('Казахстан', 'Kazakhstan', 18780000, 'Центральная Азия', 'Азия', 'Нур-Султан', (SELECT id FROM currency WHERE code = 'RUB'), '+7', '.kz', '🇰🇿');

-- ============================================
-- РЕГИОНЫ РОССИИ
-- ============================================
INSERT INTO regions (country_id, name_ru, name_en, region_type_id, population, capital, timezone) VALUES
((SELECT id FROM countries WHERE name_ru = 'Россия'), 'Москва', 'Moscow', (SELECT id FROM region_types WHERE code = 'federal_city'), 12655000, 'Москва', 'Europe/Moscow'),
((SELECT id FROM countries WHERE name_ru = 'Россия'), 'Санкт-Петербург', 'Saint Petersburg', (SELECT id FROM region_types WHERE code = 'federal_city'), 5398000, 'Санкт-Петербург', 'Europe/Moscow'),
((SELECT id FROM countries WHERE name_ru = 'Россия'), 'Республика Бурятия', 'Republic of Buryatia', (SELECT id FROM region_types WHERE code = 'republic'), 985000, 'Улан-Удэ', 'Asia/Irkutsk'),
((SELECT id FROM countries WHERE name_ru = 'Россия'), 'Московская область', 'Moscow Oblast', (SELECT id FROM region_types WHERE code = 'oblast'), 7700000, 'Красногорск', 'Europe/Moscow'),
((SELECT id FROM countries WHERE name_ru = 'Россия'), 'Новосибирская область', 'Novosibirsk Oblast', (SELECT id FROM region_types WHERE code = 'oblast'), 2800000, 'Новосибирск', 'Asia/Novosibirsk'),
((SELECT id FROM countries WHERE name_ru = 'Россия'), 'Краснодарский край', 'Krasnodar Krai', (SELECT id FROM region_types WHERE code = 'krai'), 5600000, 'Краснодар', 'Europe/Moscow'),
((SELECT id FROM countries WHERE name_ru = 'Россия'), 'Свердловская область', 'Sverdlovsk Oblast', (SELECT id FROM region_types WHERE code = 'oblast'), 4325000, 'Екатеринбург', 'Asia/Yekaterinburg'),
((SELECT id FROM countries WHERE name_ru = 'Россия'), 'Республика Татарстан', 'Republic of Tatarstan', (SELECT id FROM region_types WHERE code = 'republic'), 3890000, 'Казань', 'Europe/Moscow'),
((SELECT id FROM countries WHERE name_ru = 'Россия'), 'Нижегородская область', 'Nizhny Novgorod Oblast', (SELECT id FROM region_types WHERE code = 'oblast'), 3200000, 'Нижний Новгород', 'Europe/Moscow'),
((SELECT id FROM countries WHERE name_ru = 'Россия'), 'Челябинская область', 'Chelyabinsk Oblast', (SELECT id FROM region_types WHERE code = 'oblast'), 3470000, 'Челябинск', 'Asia/Yekaterinburg');

-- ============================================
-- РЕГИОНЫ ДЛЯ ДРУГИХ СТРАН (чтобы можно было добавить столицы)
-- ============================================
DO $$
DECLARE
    v_us_id INTEGER;
    v_china_id INTEGER;
    v_germany_id INTEGER;
    v_france_id INTEGER;
    v_uk_id INTEGER;
    v_japan_id INTEGER;
    v_region_type_id INTEGER;
BEGIN
    -- Получаем тип региона (можно использовать 'state' или 'region')
    SELECT id INTO v_region_type_id FROM region_types WHERE code = 'state' LIMIT 1;
    
    -- США
    SELECT id INTO v_us_id FROM countries WHERE name_ru = 'США';
    INSERT INTO regions (country_id, name_ru, name_en, region_type_id, population, capital, timezone) VALUES
    (v_us_id, 'Округ Колумбия', 'District of Columbia', v_region_type_id, 705000, 'Вашингтон', 'America/New_York');
    
    -- Китай
    SELECT id INTO v_china_id FROM countries WHERE name_ru = 'Китай';
    INSERT INTO regions (country_id, name_ru, name_en, region_type_id, population, capital, timezone) VALUES
    (v_china_id, 'Пекин', 'Beijing', v_region_type_id, 21540000, 'Пекин', 'Asia/Shanghai');
    
    -- Германия
    SELECT id INTO v_germany_id FROM countries WHERE name_ru = 'Германия';
    INSERT INTO regions (country_id, name_ru, name_en, region_type_id, population, capital, timezone) VALUES
    (v_germany_id, 'Берлин', 'Berlin', v_region_type_id, 3669000, 'Берлин', 'Europe/Berlin');
    
    -- Франция
    SELECT id INTO v_france_id FROM countries WHERE name_ru = 'Франция';
    INSERT INTO regions (country_id, name_ru, name_en, region_type_id, population, capital, timezone) VALUES
    (v_france_id, 'Иль-де-Франс', 'Ile-de-France', v_region_type_id, 12000000, 'Париж', 'Europe/Paris');
    
    -- Великобритания
    SELECT id INTO v_uk_id FROM countries WHERE name_ru = 'Великобритания';
    INSERT INTO regions (country_id, name_ru, name_en, region_type_id, population, capital, timezone) VALUES
    (v_uk_id, 'Большой Лондон', 'Greater London', v_region_type_id, 8982000, 'Лондон', 'Europe/London');
    
    -- Япония
    SELECT id INTO v_japan_id FROM countries WHERE name_ru = 'Япония';
    INSERT INTO regions (country_id, name_ru, name_en, region_type_id, population, capital, timezone) VALUES
    (v_japan_id, 'Токио', 'Tokyo', v_region_type_id, 13960000, 'Токио', 'Asia/Tokyo');
    
    RAISE NOTICE 'Регионы для мировых столиц созданы';
END $$;

-- ============================================
-- РАЙОНЫ БУРЯТИИ
-- ============================================
INSERT INTO districts (region_id, name_ru, name_en, district_type_id, admin_center) VALUES
((SELECT id FROM regions WHERE name_ru = 'Республика Бурятия'), 'Северо-Байкальский район', 'Severo-Baykalsky District', (SELECT id FROM district_types WHERE code = 'district'), 'Северобайкальск'),
((SELECT id FROM regions WHERE name_ru = 'Республика Бурятия'), 'Кабанский район', 'Kabansky District', (SELECT id FROM district_types WHERE code = 'district'), 'Кабанск'),
((SELECT id FROM regions WHERE name_ru = 'Республика Бурятия'), 'Баргузинский район', 'Barguzinsky District', (SELECT id FROM district_types WHERE code = 'district'), 'Баргузин'),
((SELECT id FROM regions WHERE name_ru = 'Республика Бурятия'), 'Курумканский район', 'Kurumkansky District', (SELECT id FROM district_types WHERE code = 'district'), 'Курумкан'),
((SELECT id FROM regions WHERE name_ru = 'Республика Бурятия'), 'Тункинский район', 'Tunkinsky District', (SELECT id FROM district_types WHERE code = 'district'), 'Кырен'),
((SELECT id FROM regions WHERE name_ru = 'Республика Бурятия'), 'Заиграевский район', 'Zaigraevsky District', (SELECT id FROM district_types WHERE code = 'district'), 'Заиграево');

-- ============================================
-- ОКРУГА МОСКВЫ
-- ============================================
INSERT INTO districts (region_id, name_ru, name_en, district_type_id, admin_center) VALUES
((SELECT id FROM regions WHERE name_ru = 'Москва'), 'Центральный административный округ', 'Central Administrative Okrug', (SELECT id FROM district_types WHERE code = 'district'), 'Москва'),
((SELECT id FROM regions WHERE name_ru = 'Москва'), 'Северный административный округ', 'Northern Administrative Okrug', (SELECT id FROM district_types WHERE code = 'district'), 'Москва'),
((SELECT id FROM regions WHERE name_ru = 'Москва'), 'Северо-Восточный административный округ', 'North-Eastern Administrative Okrug', (SELECT id FROM district_types WHERE code = 'district'), 'Москва'),
((SELECT id FROM regions WHERE name_ru = 'Москва'), 'Восточный административный округ', 'Eastern Administrative Okrug', (SELECT id FROM district_types WHERE code = 'district'), 'Москва'),
((SELECT id FROM regions WHERE name_ru = 'Москва'), 'Юго-Восточный административный округ', 'South-Eastern Administrative Okrug', (SELECT id FROM district_types WHERE code = 'district'), 'Москва'),
((SELECT id FROM regions WHERE name_ru = 'Москва'), 'Южный административный округ', 'Southern Administrative Okrug', (SELECT id FROM district_types WHERE code = 'district'), 'Москва'),
((SELECT id FROM regions WHERE name_ru = 'Москва'), 'Юго-Западный административный округ', 'South-Western Administrative Okrug', (SELECT id FROM district_types WHERE code = 'district'), 'Москва'),
((SELECT id FROM regions WHERE name_ru = 'Москва'), 'Западный административный округ', 'Western Administrative Okrug', (SELECT id FROM district_types WHERE code = 'district'), 'Москва'),
((SELECT id FROM regions WHERE name_ru = 'Москва'), 'Северо-Западный административный округ', 'North-Western Administrative Okrug', (SELECT id FROM district_types WHERE code = 'district'), 'Москва'),
((SELECT id FROM regions WHERE name_ru = 'Москва'), 'Зеленоградский административный округ', 'Zelenograd Administrative Okrug', (SELECT id FROM district_types WHERE code = 'district'), 'Зеленоград');

-- ============================================
-- КРУПНЫЕ ГОРОДА РОССИИ (с координатами)
-- ============================================
INSERT INTO localities (region_id, district_id, name_ru, name_en, locality_type_id, population, is_capital, is_region_capital, main_postcode, timezone, centroid) VALUES
-- Москва
((SELECT id FROM regions WHERE name_ru = 'Москва'), 
 (SELECT id FROM districts WHERE name_ru = 'Центральный административный округ' AND region_id = (SELECT id FROM regions WHERE name_ru = 'Москва')), 
 'Москва', 'Moscow', (SELECT id FROM locality_types WHERE code = 'megalopolis'), 12655000, TRUE, TRUE, '101000', 'Europe/Moscow', ST_SetSRID(ST_MakePoint(37.6173, 55.7558), 4326)),

-- Санкт-Петербург
((SELECT id FROM regions WHERE name_ru = 'Санкт-Петербург'), NULL, 
 'Санкт-Петербург', 'Saint Petersburg', (SELECT id FROM locality_types WHERE code = 'metropolis'), 5398000, FALSE, TRUE, '190000', 'Europe/Moscow', ST_SetSRID(ST_MakePoint(30.3351, 59.9343), 4326)),

-- Новосибирск
((SELECT id FROM regions WHERE name_ru = 'Новосибирская область'), NULL, 
 'Новосибирск', 'Novosibirsk', (SELECT id FROM locality_types WHERE code = 'metropolis'), 1625000, FALSE, TRUE, '630000', 'Asia/Novosibirsk', ST_SetSRID(ST_MakePoint(82.9204, 55.0302), 4326)),

-- Екатеринбург
((SELECT id FROM regions WHERE name_ru = 'Свердловская область'), NULL, 
 'Екатеринбург', 'Yekaterinburg', (SELECT id FROM locality_types WHERE code = 'metropolis'), 1495000, FALSE, TRUE, '620000', 'Asia/Yekaterinburg', ST_SetSRID(ST_MakePoint(60.6122, 56.8380), 4326)),

-- Казань
((SELECT id FROM regions WHERE name_ru = 'Республика Татарстан'), NULL, 
 'Казань', 'Kazan', (SELECT id FROM locality_types WHERE code = 'metropolis'), 1250000, FALSE, TRUE, '420000', 'Europe/Moscow', ST_SetSRID(ST_MakePoint(49.1228, 55.7887), 4326)),

-- Нижний Новгород
((SELECT id FROM regions WHERE name_ru = 'Нижегородская область'), NULL, 
 'Нижний Новгород', 'Nizhny Novgorod', (SELECT id FROM locality_types WHERE code = 'metropolis'), 1250000, FALSE, TRUE, '603000', 'Europe/Moscow', ST_SetSRID(ST_MakePoint(44.0059, 56.2965), 4326)),

-- Челябинск
((SELECT id FROM regions WHERE name_ru = 'Челябинская область'), NULL, 
 'Челябинск', 'Chelyabinsk', (SELECT id FROM locality_types WHERE code = 'metropolis'), 1200000, FALSE, TRUE, '454000', 'Asia/Yekaterinburg', ST_SetSRID(ST_MakePoint(61.4328, 55.1644), 4326)),

-- Краснодар
((SELECT id FROM regions WHERE name_ru = 'Краснодарский край'), NULL, 
 'Краснодар', 'Krasnodar', (SELECT id FROM locality_types WHERE code = 'big_city'), 932000, FALSE, TRUE, '350000', 'Europe/Moscow', ST_SetSRID(ST_MakePoint(38.9769, 45.0355), 4326));

-- ============================================
-- ГОРОДА БУРЯТИИ (с координатами)
-- ============================================
INSERT INTO localities (region_id, district_id, name_ru, name_en, locality_type_id, population, is_capital, is_region_capital, is_district_capital, main_postcode, timezone, centroid) VALUES
-- Улан-Удэ
((SELECT id FROM regions WHERE name_ru = 'Республика Бурятия'), NULL, 
 'Улан-Удэ', 'Ulan-Ude', (SELECT id FROM locality_types WHERE code = 'big_city'), 435000, FALSE, TRUE, FALSE, '670000', 'Asia/Irkutsk', ST_SetSRID(ST_MakePoint(107.6064, 51.8333), 4326)),

-- Северобайкальск
((SELECT id FROM regions WHERE name_ru = 'Республика Бурятия'), 
 (SELECT id FROM districts WHERE name_ru = 'Северо-Байкальский район' AND region_id = (SELECT id FROM regions WHERE name_ru = 'Республика Бурятия')), 
 'Северобайкальск', 'Severobaykalsk', (SELECT id FROM locality_types WHERE code = 'small_city'), 24000, FALSE, FALSE, TRUE, '671700', 'Asia/Irkutsk', ST_SetSRID(ST_MakePoint(109.3167, 55.6333), 4326)),

-- Кабанск
((SELECT id FROM regions WHERE name_ru = 'Республика Бурятия'), 
 (SELECT id FROM districts WHERE name_ru = 'Кабанский район' AND region_id = (SELECT id FROM regions WHERE name_ru = 'Республика Бурятия')), 
 'Кабанск', 'Kabansk', (SELECT id FROM locality_types WHERE code = 'town'), 6000, FALSE, FALSE, TRUE, '671200', 'Asia/Irkutsk', ST_SetSRID(ST_MakePoint(106.8333, 52.0167), 4326)),

-- Баргузин
((SELECT id FROM regions WHERE name_ru = 'Республика Бурятия'), 
 (SELECT id FROM districts WHERE name_ru = 'Баргузинский район' AND region_id = (SELECT id FROM regions WHERE name_ru = 'Республика Бурятия')), 
 'Баргузин', 'Barguzin', (SELECT id FROM locality_types WHERE code = 'town'), 5700, FALSE, FALSE, TRUE, '671610', 'Asia/Irkutsk', ST_SetSRID(ST_MakePoint(109.6167, 53.6167), 4326)),

-- Курумкан
((SELECT id FROM regions WHERE name_ru = 'Республика Бурятия'), 
 (SELECT id FROM districts WHERE name_ru = 'Курумканский район' AND region_id = (SELECT id FROM regions WHERE name_ru = 'Республика Бурятия')), 
 'Курумкан', 'Kurumkan', (SELECT id FROM locality_types WHERE code = 'town'), 5500, FALSE, FALSE, TRUE, '671640', 'Asia/Irkutsk', ST_SetSRID(ST_MakePoint(110.3167, 54.3167), 4326)),

-- Гусиноозёрск
((SELECT id FROM regions WHERE name_ru = 'Республика Бурятия'), NULL, 
 'Гусиноозёрск', 'Gusinoozyorsk', (SELECT id FROM locality_types WHERE code = 'town'), 23000, FALSE, FALSE, FALSE, '671160', 'Asia/Irkutsk', ST_SetSRID(ST_MakePoint(106.4833, 51.2833), 4326)),

-- Кяхта
((SELECT id FROM regions WHERE name_ru = 'Республика Бурятия'), NULL, 
 'Кяхта', 'Kyakhta', (SELECT id FROM locality_types WHERE code = 'town'), 20000, FALSE, FALSE, FALSE, '671840', 'Asia/Irkutsk', ST_SetSRID(ST_MakePoint(106.4500, 50.3500), 4326));

-- ============================================
-- ПОДМОСКОВНЫЕ ГОРОДА (с координатами)
-- ============================================
DO $$
DECLARE
    v_moskovskaya_id INTEGER;
BEGIN
    SELECT id INTO v_moskovskaya_id FROM regions WHERE name_ru = 'Московская область';
    
    INSERT INTO localities (region_id, name_ru, name_en, locality_type_id, population, is_capital, is_region_capital, main_postcode, timezone, centroid) VALUES
    (v_moskovskaya_id, 'Химки', 'Khimki', (SELECT id FROM locality_types WHERE code = 'city'), 257000, FALSE, FALSE, '141400', 'Europe/Moscow', ST_SetSRID(ST_MakePoint(37.4458, 55.8887), 4326)),
    (v_moskovskaya_id, 'Балашиха', 'Balashikha', (SELECT id FROM locality_types WHERE code = 'city'), 507000, FALSE, FALSE, '143900', 'Europe/Moscow', ST_SetSRID(ST_MakePoint(37.9581, 55.8095), 4326)),
    (v_moskovskaya_id, 'Одинцово', 'Odintsovo', (SELECT id FROM locality_types WHERE code = 'city'), 141000, FALSE, FALSE, '143000', 'Europe/Moscow', ST_SetSRID(ST_MakePoint(37.2773, 55.6785), 4326)),
    (v_moskovskaya_id, 'Красногорск', 'Krasnogorsk', (SELECT id FROM locality_types WHERE code = 'city'), 175000, FALSE, FALSE, '143400', 'Europe/Moscow', ST_SetSRID(ST_MakePoint(37.3308, 55.8215), 4326)),
    (v_moskovskaya_id, 'Мытищи', 'Mytishchi', (SELECT id FROM locality_types WHERE code = 'city'), 235000, FALSE, FALSE, '141000', 'Europe/Moscow', ST_SetSRID(ST_MakePoint(37.7333, 55.9167), 4326)),
    (v_moskovskaya_id, 'Люберцы', 'Lyubertsy', (SELECT id FROM locality_types WHERE code = 'city'), 207000, FALSE, FALSE, '140000', 'Europe/Moscow', ST_SetSRID(ST_MakePoint(37.8933, 55.6775), 4326));
    
    RAISE NOTICE 'Подмосковные города добавлены с ID региона: %', v_moskovskaya_id;
END $$;

-- ============================================
-- МИРОВЫЕ СТОЛИЦЫ (теперь с правильными region_id)
-- ============================================
INSERT INTO localities (region_id, name_ru, name_en, locality_type_id, population, is_capital, main_postcode, timezone, centroid) VALUES
-- Вашингтон (округ Колумбия, США)
((SELECT id FROM regions WHERE name_ru = 'Округ Колумбия'), 
 'Вашингтон', 'Washington D.C.', (SELECT id FROM locality_types WHERE code = 'city'), 705000, TRUE, '20001', 'America/New_York', ST_SetSRID(ST_MakePoint(-77.0369, 38.9072), 4326)),

-- Пекин
((SELECT id FROM regions WHERE name_ru = 'Пекин'), 
 'Пекин', 'Beijing', (SELECT id FROM locality_types WHERE code = 'megalopolis'), 21540000, TRUE, '100000', 'Asia/Shanghai', ST_SetSRID(ST_MakePoint(116.4074, 39.9042), 4326)),

-- Берлин
((SELECT id FROM regions WHERE name_ru = 'Берлин'), 
 'Берлин', 'Berlin', (SELECT id FROM locality_types WHERE code = 'metropolis'), 3669000, TRUE, '10115', 'Europe/Berlin', ST_SetSRID(ST_MakePoint(13.4050, 52.5200), 4326)),

-- Париж
((SELECT id FROM regions WHERE name_ru = 'Иль-де-Франс'), 
 'Париж', 'Paris', (SELECT id FROM locality_types WHERE code = 'megalopolis'), 2148000, TRUE, '75000', 'Europe/Paris', ST_SetSRID(ST_MakePoint(2.3522, 48.8566), 4326)),

-- Лондон
((SELECT id FROM regions WHERE name_ru = 'Большой Лондон'), 
 'Лондон', 'London', (SELECT id FROM locality_types WHERE code = 'megalopolis'), 8982000, TRUE, 'EC1A', 'Europe/London', ST_SetSRID(ST_MakePoint(-0.1278, 51.5074), 4326)),

-- Токио
((SELECT id FROM regions WHERE name_ru = 'Токио'), 
 'Токио', 'Tokyo', (SELECT id FROM locality_types WHERE code = 'megalopolis'), 13960000, TRUE, '100-0001', 'Asia/Tokyo', ST_SetSRID(ST_MakePoint(139.6917, 35.6895), 4326));

-- ============================================
-- ПРОВЕРКА
-- ============================================
DO $$
DECLARE
    v_count INTEGER;
    v_ulanude_id INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_count FROM localities;
    RAISE NOTICE 'Всего добавлено городов: %', v_count;
    
    SELECT id INTO v_ulanude_id FROM localities WHERE name_ru = 'Улан-Удэ';
    RAISE NOTICE 'Улан-Удэ ID: %', v_ulanude_id;
    
    SELECT id INTO v_ulanude_id FROM localities WHERE name_ru = 'Северобайкальск';
    RAISE NOTICE 'Северобайкальск ID: %', v_ulanude_id;
    
    SELECT id INTO v_ulanude_id FROM localities WHERE name_ru = 'Москва';
    RAISE NOTICE 'Москва ID: %', v_ulanude_id;
END $$;