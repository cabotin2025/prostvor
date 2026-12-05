-- ============================================
-- ФАЙЛ: 00_schema_setup.sql
-- НАЗНАЧЕНИЕ: Расширения, домены, ENUM типы
-- ============================================

-- Расширения
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "postgis";
CREATE EXTENSION IF NOT EXISTS "h3";          -- Для гексагональной сетки
CREATE EXTENSION IF NOT EXISTS "pgcrypto";    -- Для криптографических функций
CREATE EXTENSION IF NOT EXISTS "btree_gin";   -- Для комбинированных индексов

-- ============================================
-- ДОМЕНЫ (ПОЛЬЗОВАТЕЛЬСКИЕ ТИПЫ)
-- ============================================

-- Домен для email с валидацией
CREATE DOMAIN email_type AS VARCHAR(255)
CHECK (VALUE ~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Z|a-z]{2,}$');
COMMENT ON DOMAIN email_type IS 'Валидный email адрес';

-- Домен для телефона в международном формате
CREATE DOMAIN phone_type AS VARCHAR(25)
CHECK (VALUE ~ '^\+?[1-9]\d{1,14}$');
COMMENT ON DOMAIN phone_type IS 'Номер телефона в международном формате';

-- Домен для URL
CREATE DOMAIN url_type AS VARCHAR(255)
CHECK (VALUE ~ '^https?://[^\s/$.?#].[^\s]*$' OR VALUE IS NULL);
COMMENT ON DOMAIN url_type IS 'Валидный URL или NULL';

-- Домен для положительных десятичных чисел (финансы)
CREATE DOMAIN positive_decimal AS DECIMAL(20, 8)
CHECK (VALUE >= 0);
COMMENT ON DOMAIN positive_decimal IS 'Положительное десятичное число для финансовых операций';

-- Домен для неотрицательных целых чисел
CREATE DOMAIN non_negative_integer AS INTEGER
CHECK (VALUE >= 0);
COMMENT ON DOMAIN non_negative_integer IS 'Неотрицательное целое число';

-- ============================================
-- ENUM ТИПЫ
-- ============================================

-- Уровень срочности
CREATE TYPE urgency_level_enum AS ENUM ('low', 'normal', 'high', 'urgent');
COMMENT ON TYPE urgency_level_enum IS 'Уровень срочности: low-низкий, normal-обычный, high-высокий, urgent-критический';

-- Уровень творческого центра
CREATE TYPE creative_center_level_enum AS ENUM ('global', 'regional', 'local');
COMMENT ON TYPE creative_center_level_enum IS 'Уровень творческого центра: global-глобальный, regional-региональный, local-местный';

-- Статус транзакции
CREATE TYPE transaction_status_enum AS ENUM ('pending', 'completed', 'failed', 'cancelled', 'reversed');
COMMENT ON TYPE transaction_status_enum IS 'Статус финансовой транзакции';

-- Статус счета
CREATE TYPE account_status_enum AS ENUM ('active', 'frozen', 'closed', 'suspended');
COMMENT ON TYPE account_status_enum IS 'Статус финансового счета';

-- Пол человека
CREATE TYPE gender_enum AS ENUM ('male', 'female', 'other');
COMMENT ON TYPE gender_enum IS 'Пол: male-мужской, female-женский, other-другой';

-- Тип уведомления в очереди
CREATE TYPE job_type_enum AS ENUM (
    'send_notification',
    'generate_report',
    'process_donation',
    'send_email',
    'update_statistics',
    'cleanup_old_data',
    'create_partitions',
    'process_election'
);
COMMENT ON TYPE job_type_enum IS 'Типы задач для асинхронной очереди';