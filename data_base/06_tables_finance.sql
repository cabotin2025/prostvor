-- ============================================
-- ФАЙЛ: 06_tables_finance.sql (ФИНАЛЬНАЯ ВЕРСИЯ 3.0)
-- НАЗНАЧЕНИЕ: Финансовая подсистема
-- ============================================

-- ============================================
-- ТИПЫ СЧЕТОВ
-- ============================================
CREATE TABLE account_types (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    code VARCHAR(4) UNIQUE NOT NULL,
    description TEXT NOT NULL,
    allows_negative_balance BOOLEAN DEFAULT FALSE,
    min_balance positive_decimal DEFAULT 0,
    max_balance positive_decimal,
    interest_rate DECIMAL(5, 4) DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- ШАБЛОНЫ НОМЕРОВ СЧЕТОВ
-- ============================================
CREATE TABLE account_number_patterns (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    account_type_id SMALLINT NOT NULL REFERENCES account_types(id),
    pattern VARCHAR(50) NOT NULL,
    current_sequence INTEGER DEFAULT 0,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- СЧЕТА
-- ============================================
CREATE TABLE accounts (
    id SERIAL PRIMARY KEY,
    account_uuid UUID DEFAULT gen_random_uuid() UNIQUE,
    type_id SMALLINT NOT NULL REFERENCES account_types(id) ON DELETE RESTRICT,
    number VARCHAR(20) UNIQUE NOT NULL,
    currency_id SMALLINT NOT NULL REFERENCES currency(id),
    description TEXT,
    current_balance positive_decimal DEFAULT 0,
    available_balance positive_decimal DEFAULT 0,
    held_balance positive_decimal DEFAULT 0,
    status account_status_enum DEFAULT 'active',
    overdraft_limit positive_decimal DEFAULT 0,
    last_transaction_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    closed_at TIMESTAMPTZ,
    created_by INTEGER REFERENCES actors(id),
    updated_by INTEGER REFERENCES actors(id)
);

-- ============================================
-- ВЛАДЕЛЬЦЫ СЧЕТОВ
-- ============================================
CREATE TABLE account_owners (
    account_id INTEGER NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
    entity_type_id SMALLINT NOT NULL REFERENCES entity_types(id),
    entity_id BIGINT NOT NULL,
    role VARCHAR(50),
    is_primary BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    deleted_at TIMESTAMPTZ,
    PRIMARY KEY (account_id, entity_type_id, entity_id)
);

-- ============================================
-- ТРАНЗАКЦИИ (с партиционированием)
-- ============================================
CREATE TABLE transactions (
    id BIGSERIAL,
    transaction_uuid UUID DEFAULT gen_random_uuid(),
    transaction_type VARCHAR(50) NOT NULL CHECK (transaction_type IN (
        'deposit', 'withdrawal', 'transfer', 'fee', 'refund', 
        'exchange', 'donation', 'payment', 'adjustment'
    )),
    status transaction_status_enum NOT NULL DEFAULT 'pending',
    from_account_id INTEGER REFERENCES accounts(id),
    to_account_id INTEGER REFERENCES accounts(id),
    amount positive_decimal NOT NULL,
    currency_id SMALLINT NOT NULL REFERENCES currency(id),
    exchange_rate DECIMAL(20, 8),
    converted_amount positive_decimal,
    fee_amount positive_decimal DEFAULT 0,
    fee_currency_id SMALLINT REFERENCES currency(id),
    net_amount positive_decimal,
    project_id INTEGER REFERENCES projects(id) ON DELETE SET NULL,
    event_id INTEGER REFERENCES events(id) ON DELETE SET NULL,
    club_id INTEGER REFERENCES clubs(id) ON DELETE SET NULL,
    actor_id INTEGER REFERENCES actors(id) ON DELETE SET NULL,
    need_id BIGINT REFERENCES needs(id) ON DELETE SET NULL,
    request_id INTEGER REFERENCES requests(id) ON DELETE SET NULL,
    contract_id INTEGER REFERENCES contracts(id) ON DELETE SET NULL,
    reference_number VARCHAR(100),
    description TEXT,
    metadata JSONB DEFAULT '{}',
    effective_date DATE DEFAULT CURRENT_DATE,
    valued_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    processed_at TIMESTAMPTZ,
    created_by INTEGER REFERENCES actors(id),
    authorized_by INTEGER REFERENCES actors(id),
    reversal_of BIGINT, -- УБРАЛИ REFERENCES transactions(id)
    
    -- Первичный ключ должен включать столбец партиционирования created_at
    PRIMARY KEY (id, created_at),
    
    CONSTRAINT chk_transaction_accounts CHECK (
        (from_account_id IS NOT NULL) OR (to_account_id IS NOT NULL)
    )
) PARTITION BY RANGE (created_at);

COMMENT ON TABLE transactions IS 'Финансовые транзакции';

-- Создание партиций для 2026 года
DO $$
DECLARE
    month_num INTEGER;
    start_date TEXT;
    end_date TEXT;
    partition_name TEXT;
BEGIN
    FOR month_num IN 1..12 LOOP
        partition_name := 'transactions_2026_' || LPAD(month_num::TEXT, 2, '0');
        start_date := '2026-' || LPAD(month_num::TEXT, 2, '0') || '-01';
        
        IF month_num = 12 THEN
            end_date := '2027-01-01';
        ELSE
            end_date := '2026-' || LPAD((month_num + 1)::TEXT, 2, '0') || '-01';
        END IF;
        
        EXECUTE format('
            CREATE TABLE IF NOT EXISTS %I PARTITION OF transactions
            FOR VALUES FROM (%L) TO (%L)
        ', partition_name, start_date, end_date);
    END LOOP;
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- ИНДЕКСЫ ДЛЯ ТРАНЗАКЦИЙ
-- ============================================

-- Создаем уникальные индексы на id для каждой партиции (для быстрого поиска)
DO $$
DECLARE
    month_num INTEGER;
    partition_name TEXT;
BEGIN
    FOR month_num IN 1..12 LOOP
        partition_name := 'transactions_2026_' || LPAD(month_num::TEXT, 2, '0');
        EXECUTE format('
            CREATE UNIQUE INDEX IF NOT EXISTS %I ON %I (id)
        ', 'idx_' || partition_name || '_id', partition_name);
        
        EXECUTE format('
            CREATE UNIQUE INDEX IF NOT EXISTS %I ON %I (transaction_uuid)
        ', 'idx_' || partition_name || '_uuid', partition_name);
        
        EXECUTE format('
            CREATE INDEX IF NOT EXISTS %I ON %I (from_account_id)
        ', 'idx_' || partition_name || '_from', partition_name);
        
        EXECUTE format('
            CREATE INDEX IF NOT EXISTS %I ON %I (to_account_id)
        ', 'idx_' || partition_name || '_to', partition_name);
        
        EXECUTE format('
            CREATE INDEX IF NOT EXISTS %I ON %I (status)
        ', 'idx_' || partition_name || '_status', partition_name);
    END LOOP;
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- ДЕТАЛИЗАЦИЯ ТРАНЗАКЦИЙ (без FOREIGN KEY на transactions)
-- ============================================
CREATE TABLE transaction_items (
    id BIGSERIAL PRIMARY KEY,
    transaction_id BIGINT NOT NULL,
    account_id INTEGER NOT NULL REFERENCES accounts(id),
    item_type VARCHAR(50) CHECK (item_type IN ('principal', 'fee', 'tax', 'commission')),
    amount positive_decimal NOT NULL,
    currency_id SMALLINT NOT NULL REFERENCES currency(id),
    direction CHAR(1) CHECK (direction IN ('D', 'C')),
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE transaction_items IS 'Детализация транзакций по счетам';

-- Индексы для быстрого поиска
CREATE INDEX idx_transaction_items_transaction ON transaction_items(transaction_id);
CREATE INDEX idx_transaction_items_account ON transaction_items(account_id);

-- ============================================
-- ТРИГГЕРЫ ДЛЯ ПОДДЕРЖАНИЯ ЦЕЛОСТНОСТИ
-- ============================================

-- Функция проверки существования транзакции
CREATE OR REPLACE FUNCTION check_transaction_exists()
RETURNS TRIGGER AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM transactions WHERE id = NEW.transaction_id) THEN
        RAISE EXCEPTION 'Транзакция с ID % не существует', NEW.transaction_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Триггер на вставку и обновление
CREATE CONSTRAINT TRIGGER trigger_check_transaction_exists
    AFTER INSERT OR UPDATE ON transaction_items
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW
    EXECUTE FUNCTION check_transaction_exists();

-- Функция проверки существования reversal_of транзакции
CREATE OR REPLACE FUNCTION check_reversal_transaction_exists()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.reversal_of IS NOT NULL AND 
       NOT EXISTS (SELECT 1 FROM transactions WHERE id = NEW.reversal_of) THEN
        RAISE EXCEPTION 'Отменяемая транзакция с ID % не существует', NEW.reversal_of;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Триггер на вставку и обновление для проверки reversal_of
CREATE CONSTRAINT TRIGGER trigger_check_reversal_transaction
    AFTER INSERT OR UPDATE ON transactions
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW
    WHEN (NEW.reversal_of IS NOT NULL)
    EXECUTE FUNCTION check_reversal_transaction_exists();

-- Функция каскадного удаления
CREATE OR REPLACE FUNCTION cascade_delete_transaction_items()
RETURNS TRIGGER AS $$
BEGIN
    DELETE FROM transaction_items WHERE transaction_id = OLD.id;
    RETURN OLD;
END;
$$ LANGUAGE plpgsql;

-- Триггер на удаление транзакции
CREATE TRIGGER trigger_cascade_delete_transaction_items
    BEFORE DELETE ON transactions
    FOR EACH ROW
    EXECUTE FUNCTION cascade_delete_transaction_items();

-- ============================================
-- КУРСЫ ВАЛЮТ
-- ============================================
CREATE TABLE exchange_rates (
    id SERIAL PRIMARY KEY,
    from_currency_id SMALLINT NOT NULL REFERENCES currency(id),
    to_currency_id SMALLINT NOT NULL REFERENCES currency(id),
    rate DECIMAL(20, 8) NOT NULL CHECK (rate > 0),
    rate_type VARCHAR(20) DEFAULT 'spot' CHECK (rate_type IN ('spot', 'buy', 'sell', 'official')),
    source VARCHAR(100),
    valid_from TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    valid_to TIMESTAMPTZ,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    created_by INTEGER REFERENCES actors(id),
    
    UNIQUE (from_currency_id, to_currency_id, valid_from)
);

-- ============================================
-- КОМИССИИ ПЛАТФОРМЫ
-- ============================================
CREATE TABLE platform_fees (
    id SERIAL PRIMARY KEY,
    fee_type VARCHAR(50) NOT NULL CHECK (fee_type IN (
        'project_creation', 'event_creation', 'transaction_fee', 'donation_fee', 'withdrawal_fee'
    )),
    name VARCHAR(100) NOT NULL,
    description TEXT,
    calculation_method VARCHAR(20) NOT NULL CHECK (calculation_method IN ('percentage', 'fixed', 'mixed')),
    percentage_rate DECIMAL(5, 4),
    fixed_amount positive_decimal,
    currency_id SMALLINT REFERENCES currency(id),
    min_fee positive_decimal,
    max_fee positive_decimal,
    min_transaction_amount positive_decimal,
    is_active BOOLEAN DEFAULT TRUE,
    effective_from DATE DEFAULT CURRENT_DATE,
    effective_to DATE,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    created_by INTEGER REFERENCES actors(id)
);

-- ============================================
-- ФУНКЦИИ ДЛЯ УПРАВЛЕНИЯ ПАРТИЦИЯМИ
-- ============================================

-- Функция для автоматического создания новых партиций
CREATE OR REPLACE FUNCTION create_transaction_partition(partition_date DATE)
RETURNS void AS $$
DECLARE
    partition_name TEXT;
    start_date TEXT;
    end_date TEXT;
BEGIN
    partition_name := 'transactions_' || TO_CHAR(partition_date, 'YYYY_MM');
    start_date := TO_CHAR(partition_date, 'YYYY-MM-01');
    end_date := TO_CHAR(partition_date + INTERVAL '1 month', 'YYYY-MM-01');
    
    EXECUTE format('
        CREATE TABLE IF NOT EXISTS %I PARTITION OF transactions
        FOR VALUES FROM (%L) TO (%L)
    ', partition_name, start_date, end_date);
    
    -- Создаем необходимые индексы для новой партиции
    EXECUTE format('
        CREATE UNIQUE INDEX IF NOT EXISTS %I ON %I (id);
        CREATE UNIQUE INDEX IF NOT EXISTS %I ON %I (transaction_uuid);
        CREATE INDEX IF NOT EXISTS %I ON %I (from_account_id);
        CREATE INDEX IF NOT EXISTS %I ON %I (to_account_id);
        CREATE INDEX IF NOT EXISTS %I ON %I (status);
        CREATE INDEX IF NOT EXISTS %I ON %I (created_at);
    ', 
        'idx_' || partition_name || '_id', partition_name,
        'idx_' || partition_name || '_uuid', partition_name,
        'idx_' || partition_name || '_from', partition_name,
        'idx_' || partition_name || '_to', partition_name,
        'idx_' || partition_name || '_status', partition_name,
        'idx_' || partition_name || '_created', partition_name
    );
END;
$$ LANGUAGE plpgsql;

-- Функция для автоматического создания партиций на будущее
CREATE OR REPLACE PROCEDURE create_future_transaction_partitions(
    months_ahead INTEGER DEFAULT 3
)
LANGUAGE plpgsql AS $$
DECLARE
    v_date DATE;
    i INTEGER;
BEGIN
    FOR i IN 1..months_ahead LOOP
        v_date := DATE_TRUNC('month', CURRENT_DATE) + (i || ' months')::INTERVAL;
        PERFORM create_transaction_partition(v_date);
    END LOOP;
    
    RAISE NOTICE 'Созданы партиции для транзакций на % месяцев вперед', months_ahead;
END;
$$;

-- ============================================
-- ПРИМЕРЫ ИСПОЛЬЗОВАНИЯ (закомментированы)
-- ============================================

/*
-- Создание партиций на 3 месяца вперед
CALL create_future_transaction_partitions(3);

-- Вставка транзакции (created_at заполнится автоматически)
INSERT INTO transactions (from_account_id, to_account_id, amount, currency_id, transaction_type)
VALUES (1, 2, 100.00, 1, 'transfer');

-- Вставка транзакции с отменой
INSERT INTO transactions (from_account_id, to_account_id, amount, currency_id, transaction_type, reversal_of)
VALUES (2, 1, 100.00, 1, 'refund', 1);

-- Вставка детализации (проверка существования транзакции будет отложена до конца транзакции)
BEGIN;
INSERT INTO transactions (from_account_id, to_account_id, amount, currency_id, transaction_type)
VALUES (1, 2, 100.00, 1, 'transfer') RETURNING id INTO tx_id;
INSERT INTO transaction_items (transaction_id, account_id, amount, currency_id, direction, item_type)
VALUES (tx_id, 1, 100.00, 1, 'D', 'principal');
COMMIT;
*/