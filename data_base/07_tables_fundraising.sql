-- ============================================
-- ФАЙЛ: 07_tables_fundraising.sql (ИСПРАВЛЕННЫЙ)
-- НАЗНАЧЕНИЕ: Фандрайзинг (кампании, пожертвования)
-- ============================================

-- ============================================
-- КАМПАНИИ ПО СБОРУ СРЕДСТВ
-- ============================================
CREATE TABLE fundraising_campaigns (
    id SERIAL PRIMARY KEY,
    campaign_uuid UUID DEFAULT gen_random_uuid() UNIQUE,
    
    -- Владелец кампании (через entity_links)
    owner_link_id BIGINT REFERENCES entity_links(id) ON DELETE CASCADE,
    
    -- Основная информация
    title VARCHAR(200) NOT NULL,
    description TEXT,
    short_description TEXT,
    
    -- Цели
    target_amount positive_decimal NOT NULL,
    target_currency_id SMALLINT NOT NULL REFERENCES currency(id),
    
    -- Текущие показатели
    collected_amount positive_decimal DEFAULT 0,
    spent_amount positive_decimal DEFAULT 0,
    donor_count INTEGER DEFAULT 0,
    
    -- Статус
    status VARCHAR(20) NOT NULL DEFAULT 'draft' CHECK (status IN (
        'draft', 'active', 'paused', 'completed', 'cancelled', 'archived'
    )),
    
    -- Даты
    start_date DATE DEFAULT CURRENT_DATE,
    end_date DATE,
    
    -- Настройки
    allow_recurring BOOLEAN DEFAULT FALSE,
    allow_anonymous BOOLEAN DEFAULT TRUE,
    min_donation_amount positive_decimal,
    max_donation_amount positive_decimal,
    
    -- Визуал
    cover_image_url VARCHAR(500),
    
    -- Комиссии
    platform_fee_percentage DECIMAL(5, 4) DEFAULT 0.05,
    
    -- Автоматизация
    auto_close_on_target BOOLEAN DEFAULT TRUE,
    is_public BOOLEAN DEFAULT TRUE,
    
    -- Аудит
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    launched_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    created_by INTEGER REFERENCES actors(id),
    approved_by INTEGER REFERENCES actors(id),
    
    CONSTRAINT chk_campaign_dates CHECK (
        (end_date IS NULL) OR (start_date <= end_date)
    )
);

COMMENT ON TABLE fundraising_campaigns IS 'Кампании по сбору средств';

-- ============================================
-- ПОЖЕРТВОВАНИЯ
-- ============================================
CREATE TABLE donations (
    id BIGSERIAL PRIMARY KEY,
    donation_uuid UUID DEFAULT gen_random_uuid() UNIQUE,
    
    campaign_id INTEGER NOT NULL REFERENCES fundraising_campaigns(id) ON DELETE RESTRICT,
    
    -- Донатор
    donor_id INTEGER REFERENCES actors(id) ON DELETE SET NULL,
    donor_name VARCHAR(200),
    donor_email email_type,
    is_anonymous BOOLEAN DEFAULT FALSE,
    
    -- Суммы
    amount positive_decimal NOT NULL,
    currency_id SMALLINT NOT NULL REFERENCES currency(id),
    exchange_rate DECIMAL(20, 8),
    amount_in_target_currency positive_decimal,
    
    -- Комиссии
    platform_fee_amount positive_decimal DEFAULT 0,
    processing_fee_amount positive_decimal DEFAULT 0,
    net_amount positive_decimal,
    
    -- Тип
    donation_type VARCHAR(20) DEFAULT 'one_time' CHECK (donation_type IN ('one_time', 'monthly', 'yearly')),
    
    -- Статус
    status VARCHAR(20) NOT NULL DEFAULT 'pending' CHECK (status IN (
        'pending', 'processing', 'completed', 'failed', 'refunded'
    )),
    
    -- Рекуррентные
    is_recurring BOOLEAN DEFAULT FALSE,
    recurring_period VARCHAR(20),
    next_payment_date DATE,
    
    -- Транзакция - УБРАЛИ FOREIGN KEY
    transaction_id BIGINT,  -- больше не REFERENCES transactions(id)
    
    -- Метаданные
    payment_method VARCHAR(50),
    payment_reference VARCHAR(200),
    comment TEXT,
    dedication TEXT,
    
    -- Аудит
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    processed_at TIMESTAMPTZ,
    
    CONSTRAINT chk_donor_info CHECK (
        (donor_id IS NOT NULL) OR (donor_name IS NOT NULL AND donor_email IS NOT NULL)
    )
);

COMMENT ON TABLE donations IS 'Пожертвования в кампании сбора средств';
COMMENT ON COLUMN donations.is_anonymous IS 'Скрывать ли донатора из публичных списков';

-- Индексы для пожертвований
CREATE INDEX idx_donations_campaign ON donations(campaign_id);
CREATE INDEX idx_donations_donor ON donations(donor_id);
CREATE INDEX idx_donations_status ON donations(status);
CREATE INDEX idx_donations_transaction ON donations(transaction_id);
CREATE INDEX idx_donations_created ON donations(created_at DESC);

-- ============================================
-- БЮДЖЕТНЫЕ СТАТЬИ
-- ============================================
CREATE TABLE campaign_budget_items (
    id SERIAL PRIMARY KEY,
    campaign_id INTEGER NOT NULL REFERENCES fundraising_campaigns(id) ON DELETE CASCADE,
    
    -- Описание
    title VARCHAR(200) NOT NULL,
    description TEXT,
    category VARCHAR(100),
    
    -- Суммы
    estimated_amount positive_decimal NOT NULL CHECK (estimated_amount > 0),
    allocated_amount positive_decimal DEFAULT 0,
    spent_amount positive_decimal DEFAULT 0,
    currency_id INTEGER NOT NULL REFERENCES currency(id),
    
    -- Приоритет
    priority INTEGER DEFAULT 1,
    is_essential BOOLEAN DEFAULT TRUE,
    
    -- Статус
    status VARCHAR(20) DEFAULT 'planned' CHECK (status IN (
        'planned', 'approved', 'in_progress', 'completed', 'cancelled'
    )),
    
    -- Временные рамки
    start_date DATE,
    end_date DATE,
    
    -- Ответственный
    responsible_actor_id INTEGER REFERENCES actors(id),
    
    -- Аудит
    created_by INTEGER REFERENCES actors(id),
    approved_by INTEGER REFERENCES actors(id),
    
    -- Временные метки
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    
    CONSTRAINT chk_budget_amounts CHECK (
        spent_amount >= 0 AND
        allocated_amount >= 0 AND
        allocated_amount <= estimated_amount AND
        spent_amount <= allocated_amount
    )
);

-- Индексы для бюджетных статей
CREATE INDEX idx_budget_items_campaign ON campaign_budget_items(campaign_id);
CREATE INDEX idx_budget_items_status ON campaign_budget_items(status);
CREATE INDEX idx_budget_items_category ON campaign_budget_items(category);

-- ============================================
-- РАСХОДЫ КАМПАНИЙ
-- ============================================
CREATE TABLE campaign_expenses (
    id BIGSERIAL PRIMARY KEY,
    campaign_id INTEGER NOT NULL REFERENCES fundraising_campaigns(id) ON DELETE RESTRICT,
    budget_item_id INTEGER REFERENCES campaign_budget_items(id) ON DELETE SET NULL,
    
    -- Описание
    title VARCHAR(200) NOT NULL,
    description TEXT,
    receipt_url VARCHAR(500),
    invoice_number VARCHAR(100),
    
    -- Сумма
    amount positive_decimal NOT NULL CHECK (amount > 0),
    currency_id INTEGER NOT NULL REFERENCES currency(id),
    exchange_rate DECIMAL(20, 8),
    amount_in_campaign_currency positive_decimal,
    
    -- Получатель
    recipient_actor_id INTEGER REFERENCES actors(id) ON DELETE SET NULL,
    recipient_name VARCHAR(200),
    recipient_details TEXT,
    
    -- Платеж - УБРАЛИ FOREIGN KEY
    transaction_id BIGINT,  -- больше не REFERENCES transactions(id)
    payment_method VARCHAR(50),
    payment_date DATE,
    
    -- Статус
    status VARCHAR(20) DEFAULT 'pending' CHECK (status IN (
        'pending', 'approved', 'paid', 'rejected', 'cancelled'
    )),
    
    -- Категория
    expense_category VARCHAR(100),
    tags TEXT[],
    
    -- Аудит
    requested_by INTEGER REFERENCES actors(id),
    approved_by INTEGER REFERENCES actors(id),
    paid_by INTEGER REFERENCES actors(id),
    
    -- Временные метки
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    approved_at TIMESTAMPTZ,
    paid_at TIMESTAMPTZ
);

-- Индексы для расходов
CREATE INDEX idx_expenses_campaign ON campaign_expenses(campaign_id);
CREATE INDEX idx_expenses_status ON campaign_expenses(status);
CREATE INDEX idx_expenses_transaction ON campaign_expenses(transaction_id);

-- ============================================
-- ОБНОВЛЕНИЯ КАМПАНИЙ
-- ============================================
CREATE TABLE campaign_updates (
    id SERIAL PRIMARY KEY,
    campaign_id INTEGER NOT NULL REFERENCES fundraising_campaigns(id) ON DELETE CASCADE,
    
    title VARCHAR(200) NOT NULL,
    content TEXT NOT NULL,
    content_type VARCHAR(20) DEFAULT 'update' CHECK (content_type IN (
        'update', 'milestone', 'thank_you', 'expense_report'
    )),
    
    media_urls TEXT[],
    is_public BOOLEAN DEFAULT TRUE,
    notify_subscribers BOOLEAN DEFAULT TRUE,
    
    author_id INTEGER NOT NULL REFERENCES actors(id),
    
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    published_at TIMESTAMPTZ,
    
    view_count INTEGER DEFAULT 0,
    like_count INTEGER DEFAULT 0,
    comment_count INTEGER DEFAULT 0
);

COMMENT ON TABLE campaign_updates IS 'Новости и отчеты по кампаниям для донаторов';

-- ============================================
-- ПОДПИСКИ НА КАМПАНИИ
-- ============================================
CREATE TABLE campaign_subscriptions (
    id SERIAL PRIMARY KEY,
    campaign_id INTEGER NOT NULL REFERENCES fundraising_campaigns(id) ON DELETE CASCADE,
    subscriber_id INTEGER NOT NULL REFERENCES actors(id),
    subscription_type VARCHAR(20) DEFAULT 'updates' CHECK (subscription_type IN (
        'updates', 'milestones', 'all'
    )),
    subscribed_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    unsubscribed_at TIMESTAMPTZ,
    last_notified_at TIMESTAMPTZ,
    
    UNIQUE(campaign_id, subscriber_id)
);

COMMENT ON TABLE campaign_subscriptions IS 'Подписки пользователей на обновления кампаний';

-- ============================================
-- ТРИГГЕРЫ ДЛЯ ПОДДЕРЖАНИЯ ЦЕЛОСТНОСТИ
-- ============================================

-- Функция проверки существования транзакции для пожертвований
CREATE OR REPLACE FUNCTION check_donation_transaction_exists()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.transaction_id IS NOT NULL AND 
       NOT EXISTS (SELECT 1 FROM transactions WHERE id = NEW.transaction_id) THEN
        RAISE EXCEPTION 'Транзакция с ID % не существует', NEW.transaction_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Триггер для donations
CREATE CONSTRAINT TRIGGER trigger_check_donation_transaction
    AFTER INSERT OR UPDATE ON donations
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW
    WHEN (NEW.transaction_id IS NOT NULL)
    EXECUTE FUNCTION check_donation_transaction_exists();

-- Функция проверки существования транзакции для расходов
CREATE OR REPLACE FUNCTION check_expense_transaction_exists()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.transaction_id IS NOT NULL AND 
       NOT EXISTS (SELECT 1 FROM transactions WHERE id = NEW.transaction_id) THEN
        RAISE EXCEPTION 'Транзакция с ID % не существует', NEW.transaction_id;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Триггер для campaign_expenses
CREATE CONSTRAINT TRIGGER trigger_check_expense_transaction
    AFTER INSERT OR UPDATE ON campaign_expenses
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW
    WHEN (NEW.transaction_id IS NOT NULL)
    EXECUTE FUNCTION check_expense_transaction_exists();

-- ============================================
-- ИНДЕКСЫ
-- ============================================

-- Индексы для fundraising_campaigns
CREATE INDEX idx_fundraising_campaigns_owner ON fundraising_campaigns(owner_link_id);
CREATE INDEX idx_fundraising_campaigns_status ON fundraising_campaigns(status);
CREATE INDEX idx_fundraising_campaigns_dates ON fundraising_campaigns(start_date, end_date);
CREATE INDEX idx_fundraising_campaigns_created ON fundraising_campaigns(created_at DESC);

-- Индексы для donations
CREATE INDEX idx_donations_campaign_status ON donations(campaign_id, status);
CREATE INDEX idx_donations_donor_created ON donations(donor_id, created_at DESC);
CREATE INDEX idx_donations_recurring ON donations(is_recurring, next_payment_date) WHERE is_recurring = TRUE;

-- Индексы для campaign_updates
CREATE INDEX idx_updates_campaign ON campaign_updates(campaign_id, created_at DESC);
CREATE INDEX idx_updates_published ON campaign_updates(published_at DESC) WHERE is_public = TRUE;

-- Индексы для campaign_subscriptions
CREATE INDEX idx_subscriptions_subscriber ON campaign_subscriptions(subscriber_id);
CREATE INDEX idx_subscriptions_campaign ON campaign_subscriptions(campaign_id);

-- ============================================
-- ФУНКЦИИ
-- ============================================

-- Функция проверки возможности сбора средств для Проектов
CREATE OR REPLACE FUNCTION can_project_accept_funds(p_project_id INTEGER)
RETURNS BOOLEAN AS $$
DECLARE
    v_status_code VARCHAR(50);
BEGIN
    SELECT ps.status INTO v_status_code
    FROM projects p
    JOIN project_statuses ps ON p.project_status_id = ps.id
    WHERE p.id = p_project_id
      AND p.deleted_at IS NULL;
    
    IF NOT FOUND THEN
        RETURN FALSE;
    END IF;
    
    RETURN v_status_code IN ('formation', 'verification', 'in_progres', 'paused');
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- Функция проверки возможности сбора средств для Событий
CREATE OR REPLACE FUNCTION can_event_accept_funds(p_event_id INTEGER)
RETURNS BOOLEAN AS $$
DECLARE
    v_status_code VARCHAR(50);
BEGIN
    SELECT es.status INTO v_status_code
    FROM events e
    JOIN event_statuses es ON e.event_status_id = es.id
    WHERE e.id = p_event_id
      AND e.deleted_at IS NULL;
    
    IF NOT FOUND THEN
        RETURN FALSE;
    END IF;
    
    RETURN v_status_code IN ('formation', 'in_progres', 'paused');
END;
$$ LANGUAGE plpgsql IMMUTABLE;

-- ============================================
-- ПРИМЕРЫ ИСПОЛЬЗОВАНИЯ (закомментированы)
-- ============================================

/*
-- Создание кампании
INSERT INTO fundraising_campaigns (title, description, target_amount, target_currency_id, created_by)
VALUES ('Сбор средств на оборудование', 'Помогите нам купить новое оборудование', 100000, 1, 1);

-- Добавление пожертвования
BEGIN;
INSERT INTO donations (campaign_id, donor_id, amount, currency_id, status)
VALUES (1, 2, 1000, 1, 'completed') RETURNING id INTO donation_id;
-- Транзакция будет создана отдельно и потом связана
COMMIT;

-- Обновление статистики кампании
UPDATE fundraising_campaigns 
SET collected_amount = (
    SELECT COALESCE(SUM(amount), 0) FROM donations 
    WHERE campaign_id = 1 AND status = 'completed'
)
WHERE id = 1;
*/