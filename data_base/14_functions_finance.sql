-- ============================================
-- ФАЙЛ: 14_functions_finance.sql
-- НАЗНАЧЕНИЕ: Финансовые функции (транзакции)
-- ============================================

-- ============================================
-- СОЗДАНИЕ СЧЕТА ДЛЯ УЧАСТНИКА
-- ============================================
CREATE OR REPLACE FUNCTION create_actor_account(
    p_actor_id INTEGER,
    p_currency_code VARCHAR(4) DEFAULT 'COIN'
)
RETURNS INTEGER AS $$
DECLARE
    v_account_id INTEGER;
    v_account_number VARCHAR(20);
    v_currency_id SMALLINT;
BEGIN
    SELECT id INTO v_currency_id FROM currency WHERE code = p_currency_code;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Валюта % не найдена', p_currency_code;
    END IF;
    
    v_account_number := generate_account_number('ACTR');
    
    INSERT INTO accounts (
        type_id,
        number,
        currency_id,
        description,
        created_by
    ) VALUES (
        (SELECT id FROM account_types WHERE code = 'ACTR'),
        v_account_number,
        v_currency_id,
        'Счёт участника ID: ' || p_actor_id,
        p_actor_id
    ) RETURNING id INTO v_account_id;
    
    -- Привязываем счёт к участнику через универсальную систему
    INSERT INTO account_owners (account_id, entity_type_id, entity_id, is_primary)
    VALUES (
        v_account_id,
        (SELECT id FROM entity_types WHERE code = 'actor'),
        p_actor_id,
        TRUE
    );
    
    RETURN v_account_id;
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- ОБРАБОТКА ТРАНЗАКЦИИ
-- ============================================
CREATE OR REPLACE FUNCTION process_transaction(
    p_from_account_id INTEGER,
    p_to_account_id INTEGER,
    p_amount positive_decimal,
    p_currency_code VARCHAR(4),
    p_transaction_type VARCHAR(50),
    p_description TEXT DEFAULT NULL,
    p_metadata JSONB DEFAULT '{}',
    p_actor_id INTEGER DEFAULT NULL
)
RETURNS UUID AS $$
DECLARE
    v_transaction_uuid UUID;
    v_from_account RECORD;
    v_to_account RECORD;
    v_exchange_rate DECIMAL(20, 8) := 1;
    v_converted_amount positive_decimal;
    v_fee_amount positive_decimal := 0;
    v_net_amount positive_decimal;
    v_fee_record RECORD;
    v_platform_fee_account_id INTEGER;
    v_transaction_id BIGINT;
    v_currency_id SMALLINT;
BEGIN
    -- Получаем ID валюты
    SELECT id INTO v_currency_id FROM currency WHERE code = p_currency_code;
    
    -- Блокируем и проверяем счёт отправителя
    SELECT id, status, currency_id, current_balance, available_balance
    INTO v_from_account
    FROM accounts
    WHERE id = p_from_account_id
    FOR UPDATE NOWAIT;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Счёт отправителя с ID % не найден', p_from_account_id;
    END IF;
    
    IF v_from_account.status != 'active' THEN
        RAISE EXCEPTION 'Счёт отправителя не активен';
    END IF;
    
    IF v_from_account.currency_id != v_currency_id THEN
        RAISE EXCEPTION 'Валюта счёта отправителя не соответствует валюте операции';
    END IF;
    
    IF v_from_account.available_balance < p_amount THEN
        RAISE EXCEPTION 'Недостаточно средств. Доступно: %, требуется: %', 
            v_from_account.available_balance, p_amount;
    END IF;
    
    -- Проверяем счёт получателя
    SELECT id, status, currency_id
    INTO v_to_account
    FROM accounts
    WHERE id = p_to_account_id;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Счёт получателя с ID % не найден', p_to_account_id;
    END IF;
    
    IF v_to_account.status != 'active' THEN
        RAISE EXCEPTION 'Счёт получателя не активен';
    END IF;
    
    -- Конвертация валюты при необходимости
    IF v_from_account.currency_id != v_to_account.currency_id THEN
        SELECT rate INTO v_exchange_rate
        FROM exchange_rates
        WHERE from_currency_id = v_from_account.currency_id
            AND to_currency_id = v_to_account.currency_id
            AND is_active = TRUE
            AND (valid_to IS NULL OR valid_to > CURRENT_TIMESTAMP)
        ORDER BY valid_from DESC
        LIMIT 1;
        
        IF NOT FOUND THEN
            RAISE EXCEPTION 'Курс конвертации не найден';
        END IF;
        
        v_converted_amount := p_amount * v_exchange_rate;
    ELSE
        v_converted_amount := p_amount;
    END IF;
    
    -- Создаём транзакцию
    INSERT INTO transactions (
        transaction_type,
        from_account_id,
        to_account_id,
        amount,
        currency_id,
        exchange_rate,
        converted_amount,
        description,
        metadata,
        created_by,
        effective_date
    ) VALUES (
        p_transaction_type,
        p_from_account_id,
        p_to_account_id,
        p_amount,
        v_from_account.currency_id,
        v_exchange_rate,
        v_converted_amount,
        p_description,
        p_metadata,
        COALESCE(p_actor_id, get_system_actor_id()),
        CURRENT_DATE
    ) RETURNING id, transaction_uuid INTO v_transaction_id, v_transaction_uuid;
    
    -- Обновляем балансы
    UPDATE accounts 
    SET current_balance = current_balance - p_amount,
        available_balance = available_balance - p_amount,
        last_transaction_at = CURRENT_TIMESTAMP,
        updated_at = CURRENT_TIMESTAMP
    WHERE id = p_from_account_id;
    
    UPDATE accounts 
    SET current_balance = current_balance + v_converted_amount,
        available_balance = available_balance + v_converted_amount,
        last_transaction_at = CURRENT_TIMESTAMP,
        updated_at = CURRENT_TIMESTAMP
    WHERE id = p_to_account_id;
    
    -- Обновляем статус транзакции
    UPDATE transactions 
    SET status = 'completed',
        processed_at = CURRENT_TIMESTAMP
    WHERE id = v_transaction_id;
    
    -- Асинхронно логируем успех (чтобы не замедлять транзакцию)
    PERFORM enqueue_job(
        'update_statistics',
        jsonb_build_object(
            'type', 'transaction_completed',
            'transaction_uuid', v_transaction_uuid,
            'amount', p_amount,
            'currency', p_currency_code
        ),
        9 -- низкий приоритет
    );
    
    RETURN v_transaction_uuid;
    
EXCEPTION
    WHEN lock_not_available THEN
        RAISE EXCEPTION 'Счёт % временно заблокирован. Повторите попытку позже.', p_from_account_id;
    WHEN OTHERS THEN
        -- Логируем ошибку асинхронно
        PERFORM enqueue_job(
            'update_statistics',
            jsonb_build_object(
                'type', 'transaction_failed',
                'error', SQLERRM,
                'from_account', p_from_account_id,
                'to_account', p_to_account_id,
                'amount', p_amount,
                'currency', p_currency_code
            ),
            9
        );
        RAISE;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

COMMENT ON FUNCTION process_transaction IS 'Обрабатывает финансовую транзакцию между счетами';

-- ============================================
-- ОБРАБОТКА ПОЖЕРТВОВАНИЯ
-- ============================================
CREATE OR REPLACE FUNCTION process_donation(
    p_campaign_uuid UUID,
    p_amount positive_decimal,
    p_currency_code VARCHAR(4),
    p_donor_id INTEGER DEFAULT NULL,
    p_donor_name VARCHAR(200) DEFAULT NULL,
    p_donor_email email_type DEFAULT NULL,
    p_is_anonymous BOOLEAN DEFAULT FALSE,
    p_payment_method VARCHAR(50) DEFAULT 'card',
    p_comment TEXT DEFAULT NULL
)
RETURNS UUID AS $$
DECLARE
    v_donation_uuid UUID;
    v_campaign_id INTEGER;
    v_campaign RECORD;
    v_donor_account_id INTEGER;
    v_campaign_account_id INTEGER;
    v_currency_id SMALLINT;
    v_exchange_rate DECIMAL(20, 8);
    v_amount_in_target_currency positive_decimal;
    v_platform_fee_amount positive_decimal;
    v_net_amount positive_decimal;
    v_transaction_uuid UUID;
    v_donation_id BIGINT;
BEGIN
    -- Получаем информацию о кампании
    SELECT fc.*, acc.id as account_id
    INTO v_campaign
    FROM fundraising_campaigns fc
    LEFT JOIN account_owners ao ON ao.entity_type_id = (SELECT id FROM entity_types WHERE code = 'fundraising_campaign')
                               AND ao.entity_id = fc.id
    LEFT JOIN accounts acc ON ao.account_id = acc.id
    WHERE fc.campaign_uuid = p_campaign_uuid;
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Кампания не найдена';
    END IF;
    
    IF v_campaign.status != 'active' THEN
        RAISE EXCEPTION 'Кампания не активна. Текущий статус: %', v_campaign.status;
    END IF;
    
    -- Проверяем дату окончания
    IF v_campaign.end_date IS NOT NULL AND v_campaign.end_date < CURRENT_DATE THEN
        RAISE EXCEPTION 'Срок кампании истек';
    END IF;
    
    -- Получаем ID валюты
    SELECT id INTO v_currency_id FROM currency WHERE code = p_currency_code;
    
    -- Конвертация в целевую валюту
    IF v_currency_id != v_campaign.target_currency_id THEN
        SELECT rate INTO v_exchange_rate
        FROM exchange_rates
        WHERE from_currency_id = v_currency_id
            AND to_currency_id = v_campaign.target_currency_id
            AND is_active = TRUE
            AND (valid_to IS NULL OR valid_to > CURRENT_TIMESTAMP)
        ORDER BY valid_from DESC
        LIMIT 1;
        
        IF NOT FOUND THEN
            RAISE EXCEPTION 'Курс конвертации не найден';
        END IF;
        
        v_amount_in_target_currency := p_amount * v_exchange_rate;
    ELSE
        v_exchange_rate := 1;
        v_amount_in_target_currency := p_amount;
    END IF;
    
    -- Рассчитываем комиссию
    v_platform_fee_amount := v_amount_in_target_currency * v_campaign.platform_fee_percentage;
    v_net_amount := v_amount_in_target_currency - v_platform_fee_amount;
    
    -- Если донатор авторизован, списываем с его счёта
    IF p_donor_id IS NOT NULL THEN
        SELECT account_id INTO v_donor_account_id
        FROM account_owners
        WHERE entity_type_id = (SELECT id FROM entity_types WHERE code = 'actor')
          AND entity_id = p_donor_id
          AND deleted_at IS NULL
        LIMIT 1;
        
        IF v_donor_account_id IS NULL THEN
            RAISE EXCEPTION 'У донатора нет счёта';
        END IF;
        
        -- Создаём транзакцию
        v_transaction_uuid := process_transaction(
            p_from_account_id => v_donor_account_id,
            p_to_account_id => v_campaign.account_id,
            p_amount => p_amount,
            p_currency_code => p_currency_code,
            p_transaction_type => 'donation',
            p_description => 'Пожертвование в кампанию: ' || p_campaign_uuid,
            p_metadata => jsonb_build_object(
                'campaign_uuid', p_campaign_uuid,
                'is_anonymous', p_is_anonymous
            ),
            p_actor_id => p_donor_id
        );
    END IF;
    
    -- Создаём запись пожертвования
    INSERT INTO donations (
        campaign_id,
        donor_id,
        donor_name,
        donor_email,
        is_anonymous,
        amount,
        currency_id,
        exchange_rate,
        amount_in_target_currency,
        platform_fee_amount,
        net_amount,
        payment_method,
        comment,
        status
    ) VALUES (
        v_campaign.id,
        p_donor_id,
        CASE WHEN p_is_anonymous THEN NULL ELSE p_donor_name END,
        CASE WHEN p_is_anonymous THEN NULL ELSE p_donor_email END,
        p_is_anonymous,
        p_amount,
        v_currency_id,
        v_exchange_rate,
        v_amount_in_target_currency,
        v_platform_fee_amount,
        v_net_amount,
        p_payment_method,
        p_comment,
        'completed'
    ) RETURNING id, donation_uuid INTO v_donation_id, v_donation_uuid;
    
    -- Обновляем статистику кампании
    UPDATE fundraising_campaigns
    SET collected_amount = collected_amount + v_net_amount,
        donor_count = donor_count + 1,
        updated_at = CURRENT_TIMESTAMP
    WHERE id = v_campaign.id;
    
    -- Если достигли цели, асинхронно запускаем завершение
    IF v_campaign.collected_amount + v_net_amount >= v_campaign.target_amount 
       AND v_campaign.auto_close_on_target THEN
        PERFORM enqueue_job(
            'process_donation',
            jsonb_build_object(
                'action', 'complete_campaign',
                'campaign_id', v_campaign.id
            )
        );
    END IF;
    
    RETURN v_donation_uuid;
END;
$$ LANGUAGE plpgsql;