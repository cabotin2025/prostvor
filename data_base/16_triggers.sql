-- ============================================
-- ФАЙЛ: 16_triggers.sql (ИСПРАВЛЕННЫЙ)
-- НАЗНАЧЕНИЕ: Триггеры (только лёгкие операции)
-- ============================================

-- Убедимся, что функция update_updated_at_column существует
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Убедимся, что функция set_audit_fields существует
CREATE OR REPLACE FUNCTION set_audit_fields()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        NEW.created_by := COALESCE(NEW.created_by, get_system_actor_id());
        NEW.updated_by := COALESCE(NEW.updated_by, get_system_actor_id());
    ELSIF TG_OP = 'UPDATE' THEN
        NEW.updated_by := COALESCE(NEW.updated_by, get_system_actor_id());
        NEW.updated_at := CURRENT_TIMESTAMP;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- ТРИГГЕРЫ ДЛЯ ОБНОВЛЕНИЯ TIMESTAMP
-- ============================================

DROP TRIGGER IF EXISTS trigger_update_actors_timestamp ON actors;
CREATE TRIGGER trigger_update_actors_timestamp
    BEFORE UPDATE ON actors
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS trigger_update_projects_timestamp ON projects;
CREATE TRIGGER trigger_update_projects_timestamp
    BEFORE UPDATE ON projects
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS trigger_update_events_timestamp ON events;
CREATE TRIGGER trigger_update_events_timestamp
    BEFORE UPDATE ON events
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS trigger_update_needs_timestamp ON needs;
CREATE TRIGGER trigger_update_needs_timestamp
    BEFORE UPDATE ON needs
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS trigger_update_requests_timestamp ON requests;
CREATE TRIGGER trigger_update_requests_timestamp
    BEFORE UPDATE ON requests
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS trigger_update_offers_timestamp ON offers;
CREATE TRIGGER trigger_update_offers_timestamp
    BEFORE UPDATE ON offers
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS trigger_update_negotiations_timestamp ON negotiations;
CREATE TRIGGER trigger_update_negotiations_timestamp
    BEFORE UPDATE ON negotiations
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

DROP TRIGGER IF EXISTS trigger_update_contracts_timestamp ON contracts;
CREATE TRIGGER trigger_update_contracts_timestamp
    BEFORE UPDATE ON contracts
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();

-- ============================================
-- ТРИГГЕРЫ ДЛЯ ЗАПОЛНЕНИЯ ПОЛЕЙ АУДИТА
-- ============================================

DROP TRIGGER IF EXISTS trigger_set_actors_audit ON actors;
CREATE TRIGGER trigger_set_actors_audit
    BEFORE INSERT OR UPDATE ON actors
    FOR EACH ROW
    EXECUTE FUNCTION set_audit_fields();

DROP TRIGGER IF EXISTS trigger_set_projects_audit ON projects;
CREATE TRIGGER trigger_set_projects_audit
    BEFORE INSERT OR UPDATE ON projects
    FOR EACH ROW
    EXECUTE FUNCTION set_audit_fields();

DROP TRIGGER IF EXISTS trigger_set_events_audit ON events;
CREATE TRIGGER trigger_set_events_audit
    BEFORE INSERT OR UPDATE ON events
    FOR EACH ROW
    EXECUTE FUNCTION set_audit_fields();

-- ============================================
-- ТРИГГЕРЫ СОЗДАНИЯ СЧЕТОВ
-- ============================================
CREATE OR REPLACE FUNCTION create_actor_account_trigger()
RETURNS TRIGGER AS $$
BEGIN
    PERFORM create_actor_account(NEW.id, 'COIN');
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_create_actor_account ON actors;
CREATE TRIGGER trigger_create_actor_account
    AFTER INSERT ON actors
    FOR EACH ROW
    EXECUTE FUNCTION create_actor_account_trigger();

-- ============================================
-- ТРИГГЕР ПРОВЕРКИ КРИТИЧЕСКИХ ПОТРЕБНОСТЕЙ
-- ============================================
CREATE OR REPLACE FUNCTION check_critical_needs_before_status_change()
RETURNS TRIGGER AS $$
DECLARE
    v_unfulfilled_critical INTEGER;
    v_target_status VARCHAR(20);
BEGIN
    -- Проверяем только переход в 'in_progres'
    IF TG_TABLE_NAME = 'projects' THEN
        SELECT status INTO v_target_status FROM project_statuses WHERE id = NEW.project_status_id;
        IF v_target_status = 'in_progres' THEN
            SELECT COUNT(*) INTO v_unfulfilled_critical
            FROM needs n
            JOIN need_types nt ON n.need_type_id = nt.id
            WHERE n.owner_category_id = (SELECT id FROM need_owner_categories WHERE code = 'project')
              AND n.owner_id = NEW.id
              AND n.is_critical = TRUE
              AND n.status != 'fulfilled'
              AND n.deleted_at IS NULL;
            
            IF v_unfulfilled_critical > 0 THEN
                RAISE EXCEPTION 'Невозможно начать работу: есть невыполненные критические потребности';
            END IF;
        END IF;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_check_critical_needs_projects ON projects;
CREATE TRIGGER trigger_check_critical_needs_projects
    BEFORE UPDATE OF project_status_id ON projects
    FOR EACH ROW
    EXECUTE FUNCTION check_critical_needs_before_status_change();

-- ============================================
-- ТРИГГЕР СОЗДАНИЯ ЗАПРОСА ИЗ ПОТРЕБНОСТИ
-- ============================================
CREATE OR REPLACE FUNCTION trigger_create_request_on_need()
RETURNS TRIGGER AS $$
BEGIN
    -- Для критических потребностей создаём запрос сразу
    IF NEW.is_critical AND NEW.status = 'active' THEN
        -- Асинхронно создаём запрос
        PERFORM enqueue_job(
            'process_donation',
            jsonb_build_object(
                'action', 'create_request',
                'need_id', NEW.id,
                'created_by', NEW.created_by
            )
        );
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_create_request_on_critical_need ON needs;
CREATE TRIGGER trigger_create_request_on_critical_need
    AFTER INSERT ON needs
    FOR EACH ROW
    WHEN (NEW.is_critical = TRUE)
    EXECUTE FUNCTION trigger_create_request_on_need();

-- ============================================
-- ТРИГГЕР ОБНОВЛЕНИЯ СТАТИСТИКИ КАМПАНИИ
-- ============================================
CREATE OR REPLACE FUNCTION trigger_update_campaign_stats()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' AND NEW.status = 'completed' THEN
        UPDATE fundraising_campaigns
        SET 
            collected_amount = collected_amount + NEW.net_amount,
            donor_count = donor_count + 1,
            updated_at = CURRENT_TIMESTAMP
        WHERE id = NEW.campaign_id;
        
        -- Проверяем достижение цели асинхронно
        PERFORM enqueue_job(
            'update_statistics',
            jsonb_build_object(
                'type', 'check_campaign_target',
                'campaign_id', NEW.campaign_id
            ),
            9
        );
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trigger_update_campaign_stats ON donations;
CREATE TRIGGER trigger_update_campaign_stats
    AFTER INSERT ON donations
    FOR EACH ROW
    EXECUTE FUNCTION trigger_update_campaign_stats();

-- ============================================
-- ТРИГГЕР ДЛЯ ПРОВЕРКИ ТРАНЗАКЦИЙ (ИЗ 07_tables_fundraising.sql)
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
DROP TRIGGER IF EXISTS trigger_check_donation_transaction ON donations;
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
DROP TRIGGER IF EXISTS trigger_check_expense_transaction ON campaign_expenses;
CREATE CONSTRAINT TRIGGER trigger_check_expense_transaction
    AFTER INSERT OR UPDATE ON campaign_expenses
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW
    WHEN (NEW.transaction_id IS NOT NULL)
    EXECUTE FUNCTION check_expense_transaction_exists();

-- ============================================
-- ТРИГГЕРЫ ДЛЯ ПРОВЕРКИ REVERSAL_OF (ИЗ 06_tables_finance.sql)
-- ============================================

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

-- Триггер для проверки reversal_of
DROP TRIGGER IF EXISTS trigger_check_reversal_transaction ON transactions;
CREATE CONSTRAINT TRIGGER trigger_check_reversal_transaction
    AFTER INSERT OR UPDATE ON transactions
    DEFERRABLE INITIALLY DEFERRED
    FOR EACH ROW
    WHEN (NEW.reversal_of IS NOT NULL)
    EXECUTE FUNCTION check_reversal_transaction_exists();

-- Функция каскадного удаления для transaction_items
CREATE OR REPLACE FUNCTION cascade_delete_transaction_items()
RETURNS TRIGGER AS $$
BEGIN
    DELETE FROM transaction_items WHERE transaction_id = OLD.id;
    RETURN OLD;
END;
$$ LANGUAGE plpgsql;

-- Триггер на удаление транзакции
DROP TRIGGER IF EXISTS trigger_cascade_delete_transaction_items ON transactions;
CREATE TRIGGER trigger_cascade_delete_transaction_items
    BEFORE DELETE ON transactions
    FOR EACH ROW
    EXECUTE FUNCTION cascade_delete_transaction_items();