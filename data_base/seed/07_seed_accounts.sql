-- ============================================
-- ФАЙЛ: 07_seed_accounts.sql
-- НАЗНАЧЕНИЕ: Финансовые справочники и начальные счета
-- ============================================

TRUNCATE TABLE account_types CASCADE;
TRUNCATE TABLE account_number_patterns CASCADE;
TRUNCATE TABLE platform_fees CASCADE;
TRUNCATE TABLE exchange_rates CASCADE;

-- ============================================
-- ТИПЫ СЧЕТОВ
-- ============================================
INSERT INTO account_types (code, description, allows_negative_balance) VALUES
('ACTR', 'Счёт участника (физического или юридического лица)', FALSE),
('PRJ', 'Счёт проекта (для сбора и расходования средств проекта)', FALSE),
('EVNT', 'Счёт события (для финансирования мероприятия)', FALSE),
('CLB', 'Счёт клуба (для клубной деятельности)', FALSE),
('CNTR', 'Счёт творческого центра (для централизованных средств)', TRUE),
('PLTF', 'Счёт платформы (основной и комиссионный счета)', TRUE);

-- ============================================
-- ШАБЛОНЫ НОМЕРОВ СЧЕТОВ (только для справки, не используются)
-- ============================================
INSERT INTO account_number_patterns (account_type_id, pattern, description) VALUES
((SELECT id FROM account_types WHERE code = 'ACTR'), 'ACTR-{YYYYMM}-{SEQ:6}', 'Счета участников: ACTR-202401-000001'),
((SELECT id FROM account_types WHERE code = 'PRJ'), 'PRJ-{YYYYMM}-{SEQ:6}', 'Счета проектов: PRJ-202401-000001'),
((SELECT id FROM account_types WHERE code = 'EVNT'), 'EVNT-{YYYYMM}-{SEQ:6}', 'Счета событий: EVNT-202401-000001'),
((SELECT id FROM account_types WHERE code = 'CLB'), 'CLB-{YYYYMM}-{SEQ:6}', 'Счета клубов: CLB-202401-000001'),
((SELECT id FROM account_types WHERE code = 'CNTR'), 'CNTR-{SEQ:8}', 'Счета творческих центров: CNTR-00000001'),
((SELECT id FROM account_types WHERE code = 'PLTF'), 'PLTF-{SEQ:8}', 'Счета платформы: PLTF-00000001');

-- ============================================
-- КОМИССИИ ПЛАТФОРМЫ
-- ============================================
INSERT INTO platform_fees (
    fee_type, name, description, calculation_method, percentage_rate,
    fixed_amount, currency_id, min_fee, max_fee
) VALUES
('project_creation', 'Создание коммерческого проекта', 'Комиссия за создание коммерческого проекта', 'fixed', NULL, 100, 
 (SELECT id FROM currency WHERE code = 'COIN'), 100, 100),

('event_creation', 'Создание коммерческого события', 'Комиссия за создание коммерческого события', 'fixed', NULL, 50, 
 (SELECT id FROM currency WHERE code = 'COIN'), 50, 50),

('transaction_fee', 'Комиссия за сделку', '1% от суммы сделки товаров/услуг', 'percentage', 0.01, NULL, NULL, 1, 1000),

('donation_fee', 'Комиссия за донаты', '5% от суммы доната', 'percentage', 0.05, NULL, NULL, 1, 5000),

('withdrawal_fee', 'Комиссия за вывод средств', 'Фиксированная комиссия за вывод', 'fixed', NULL, 10, 
 (SELECT id FROM currency WHERE code = 'COIN'), 10, 10);

-- ============================================
-- НАЧАЛЬНЫЕ КУРСЫ ВАЛЮТ
-- ============================================
INSERT INTO exchange_rates (from_currency_id, to_currency_id, rate, rate_type) VALUES
-- COIN к основным валютам
((SELECT id FROM currency WHERE code = 'COIN'), (SELECT id FROM currency WHERE code = 'RUB'), 1, 'official'),
((SELECT id FROM currency WHERE code = 'RUB'), (SELECT id FROM currency WHERE code = 'COIN'), 1, 'official'),

((SELECT id FROM currency WHERE code = 'COIN'), (SELECT id FROM currency WHERE code = 'USD'), 0.011, 'spot'),
((SELECT id FROM currency WHERE code = 'USD'), (SELECT id FROM currency WHERE code = 'COIN'), 90.91, 'spot'),

((SELECT id FROM currency WHERE code = 'COIN'), (SELECT id FROM currency WHERE code = 'EUR'), 0.010, 'spot'),
((SELECT id FROM currency WHERE code = 'EUR'), (SELECT id FROM currency WHERE code = 'COIN'), 100.00, 'spot'),

-- Рубль к доллару и евро
((SELECT id FROM currency WHERE code = 'RUB'), (SELECT id FROM currency WHERE code = 'USD'), 0.011, 'spot'),
((SELECT id FROM currency WHERE code = 'USD'), (SELECT id FROM currency WHERE code = 'RUB'), 90.91, 'spot'),

((SELECT id FROM currency WHERE code = 'RUB'), (SELECT id FROM currency WHERE code = 'EUR'), 0.010, 'spot'),
((SELECT id FROM currency WHERE code = 'EUR'), (SELECT id FROM currency WHERE code = 'RUB'), 100.00, 'spot');

-- ============================================
-- СОЗДАНИЕ СЧЕТОВ ПЛАТФОРМЫ (с явными номерами)
-- ============================================
DO $$
DECLARE
    v_coin_id INTEGER;
    v_platform_type_id INTEGER;
    v_account_count INTEGER;
BEGIN
    -- Получаем ID валюты COIN и типа счета платформы
    SELECT id INTO v_coin_id FROM currency WHERE code = 'COIN';
    SELECT id INTO v_platform_type_id FROM account_types WHERE code = 'PLTF';
    
    -- Проверяем, есть ли уже счета платформы
    SELECT COUNT(*) INTO v_account_count FROM accounts 
    WHERE type_id = v_platform_type_id;
    
    IF v_account_count = 0 THEN
        -- Создаём основной счёт платформы
        INSERT INTO accounts (
            type_id,
            number,
            currency_id,
            description,
            current_balance
        ) VALUES (
            v_platform_type_id,
            'PLTF-MAIN-001',
            v_coin_id,
            'Основной операционный счёт платформы',
            0
        );
        
        -- Создаём счёт для комиссий
        INSERT INTO accounts (
            type_id,
            number,
            currency_id,
            description,
            current_balance
        ) VALUES (
            v_platform_type_id,
            'PLTF-FEES-001',
            v_coin_id,
            'Счёт для сбора комиссий платформы',
            0
        );
        
        RAISE NOTICE 'Созданы счета платформы: PLTF-MAIN-001 и PLTF-FEES-001';
    ELSE
        RAISE NOTICE 'Счета платформы уже существуют, пропускаем создание';
    END IF;
END $$;