-- ============================================
-- ФАЙЛ: 02_tables_entities.sql 
-- НАЗНАЧЕНИЕ: Основные сущности (акторы, проекты, события)
-- ============================================

-- ============================================
-- ТИПЫ УЧАСТНИКОВ
-- ============================================
CREATE TABLE actor_types (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    code VARCHAR(50) UNIQUE NOT NULL,
    name VARCHAR(50) NOT NULL,
    icon_link VARCHAR(255),
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE actor_types IS 'Типы участников: person, community, organization';

-- ============================================
-- СТАТУСЫ УЧАСТНИКОВ
-- ============================================
CREATE TABLE actor_statuses (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    status VARCHAR(50) UNIQUE NOT NULL,
    category VARCHAR(30) NOT NULL,
    level INTEGER,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE actor_statuses IS 'Статусы участников';
COMMENT ON COLUMN actor_statuses.category IS 'Категория статуса: hierarchical-иерархический, club-клубный, project-проектный';

-- ============================================
-- ТИПЫ ПУБЛИЧНОСТИ
-- ============================================
CREATE TABLE public_types (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    type VARCHAR(20) NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE public_types IS 'Типы публичности: public, non-public';

-- ============================================
-- ТИПЫ КОММЕРЦИАЛИЗАЦИИ
-- ============================================
CREATE TABLE commercial_types (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    type VARCHAR(20) NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE commercial_types IS 'Типы коммерциализации: commercial, non-commercial';

-- ============================================
-- ФУНКЦИИ (КОМПЕТЕНЦИИ)
-- ============================================
CREATE TABLE functions (
    id SERIAL PRIMARY KEY,
    title VARCHAR(100) NOT NULL,
    description TEXT,
    keywords TEXT[] DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL
);

COMMENT ON TABLE functions IS 'Функции/компетенции участников';

-- ============================================
-- УРОВНИ ФУНКЦИЙ
-- ============================================
CREATE TABLE function_levels (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    level VARCHAR(50) NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE function_levels IS 'Уровни компетенции: amateur, professional, expert';

-- ============================================
-- ТВОРЧЕСКИЕ НАПРАВЛЕНИЯ
-- ============================================
CREATE TABLE directions (
    id SERIAL PRIMARY KEY,
    category VARCHAR(50) NOT NULL,
    type VARCHAR(50),
    name VARCHAR(50) NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL
);

COMMENT ON TABLE directions IS 'Творческие направления';

-- ============================================
-- СТАТУСЫ СОБЫТИЙ
-- ============================================
CREATE TABLE event_statuses (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    status VARCHAR(50) NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE event_statuses IS 'Статусы событий';

-- ============================================
-- СТАТУСЫ ПОДСОБЫТИЙ
-- ============================================
CREATE TABLE sub_event_statuses (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    status VARCHAR(50) NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE sub_event_statuses IS 'Статусы подсобытий';

-- ============================================
-- СТАТУСЫ ПРОЕКТОВ
-- ============================================
CREATE TABLE project_statuses (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    status VARCHAR(50) NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE project_statuses IS 'Статусы проектов';

-- ============================================
-- УЧАСТНИКИ (ЯДРО СИСТЕМЫ)
-- ============================================
CREATE TABLE actors (
    id SERIAL PRIMARY KEY,
    nickname VARCHAR(50) NOT NULL,
    actor_type_id SMALLINT NOT NULL REFERENCES actor_types(id) ON DELETE RESTRICT,
    locality_id INTEGER REFERENCES localities(id),
    geom GEOGRAPHY(POINT, 4326),
    -- h3_index h3index GENERATED ALWAYS AS (h3_geo_to_h3(geom::geometry, 9)) STORED, -- закомментировано
    color_frame VARCHAR(20),
    keywords TEXT[] DEFAULT '{}',
    attachment VARCHAR(255),
    is_verified BOOLEAN DEFAULT FALSE,
    is_active BOOLEAN DEFAULT TRUE,
    deleted_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by INTEGER REFERENCES actors(id),
    updated_by INTEGER REFERENCES actors(id),
    
    CONSTRAINT check_nickname_format 
        CHECK (nickname !~ '^[0-9]+$' AND nickname ~ '^[A-Za-zА-Яа-яЁё0-9_\-\. ]+$')
);

COMMENT ON TABLE actors IS 'Участники платформы';
COMMENT ON COLUMN actors.nickname IS 'Псевдоним, не может содержать только цифры';
--COMMENT ON COLUMN actors.h3_index IS 'H3 индекс для быстрого геопоиска';

-- ============================================
-- РАСШИРЕННАЯ ИНФОРМАЦИЯ ОБ УЧАСТНИКАХ
-- ============================================
CREATE TABLE actor_details (
    actor_id INTEGER PRIMARY KEY REFERENCES actors(id) ON DELETE CASCADE,
    first_name VARCHAR(100),
    patronymic VARCHAR(100),
    last_name VARCHAR(100),
    gender gender_enum,
    birth_date DATE,
    full_title VARCHAR(300),
    representative_name VARCHAR(100),
    representative_lastname VARCHAR(100),
    director_name VARCHAR(100),
    director_lastname VARCHAR(100),
    email email_type,
    email_2 email_type,
    phone phone_type,
    phone_2 phone_type,
    post_code VARCHAR(20),
    address TEXT,
    inn VARCHAR(12),
    snils VARCHAR(15),
    ogrn VARCHAR(13),
    kpp VARCHAR(9),
    social_links JSONB DEFAULT '{}',
    payment_details JSONB,
    personal_info TEXT,
    web_page url_type,
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE actor_details IS 'Расширенная информация об участниках';

-- ============================================
-- ПРОЕКТЫ
-- ============================================
CREATE TABLE projects (
    id SERIAL PRIMARY KEY,
    project_uuid UUID DEFAULT gen_random_uuid() UNIQUE,
    title VARCHAR(100) NOT NULL,
    full_title VARCHAR(200),
    description TEXT,
    commercial_type_id SMALLINT NOT NULL REFERENCES commercial_types(id) DEFAULT 2,
    public_type_id SMALLINT NOT NULL REFERENCES public_types(id) DEFAULT 1,
    direction_id INTEGER NOT NULL REFERENCES directions(id),
    locality_id INTEGER NOT NULL REFERENCES localities(id),
    author_id INTEGER NOT NULL REFERENCES actors(id),
    director_id INTEGER NOT NULL REFERENCES actors(id),
    project_tutor_id INTEGER REFERENCES actors(id),
    project_admin_id INTEGER REFERENCES actors(id),
    direct_tutor_id INTEGER REFERENCES actors(id),
    project_status_id SMALLINT NOT NULL REFERENCES project_statuses(id),
    start_date DATE,
    end_date DATE,
    start_time TIME,
    end_time TIME,
    keywords TEXT[] DEFAULT '{}',
    geom GEOGRAPHY(POINT, 4326),
    -- h3_index h3index GENERATED ALWAYS AS (h3_geo_to_h3(geom::geometry, 9)) STORED, -- закомментировано
    attachment VARCHAR(255),
    deleted_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by INTEGER REFERENCES actors(id),
    updated_by INTEGER REFERENCES actors(id),
    
    CONSTRAINT chk_project_dates CHECK (start_date <= end_date OR end_date IS NULL)
);

COMMENT ON TABLE projects IS 'Творческие проекты';
COMMENT ON COLUMN projects.project_uuid IS 'Публичный идентификатор проекта';

-- ============================================
-- СОБЫТИЯ
-- ============================================
CREATE TABLE events (
    id SERIAL PRIMARY KEY,
    event_uuid UUID DEFAULT gen_random_uuid() UNIQUE,
    title VARCHAR(200) NOT NULL,
    description TEXT,
    commercial_type_id SMALLINT NOT NULL REFERENCES commercial_types(id) DEFAULT 2,
    public_type_id SMALLINT NOT NULL REFERENCES public_types(id) DEFAULT 1,
    event_status_id SMALLINT NOT NULL REFERENCES event_statuses(id) DEFAULT 1,
    locality_id INTEGER NOT NULL REFERENCES localities(id),
    author_id INTEGER NOT NULL REFERENCES actors(id),
    event_admin_id INTEGER REFERENCES actors(id),
    start_date DATE NOT NULL,
    end_date DATE,
    start_time TIME,
    end_time TIME,
    keywords TEXT[] DEFAULT '{}',
    geom GEOGRAPHY(POINT, 4326),
    -- h3_index h3index GENERATED ALWAYS AS (h3_geo_to_h3(geom::geometry, 9)) STORED, -- закомментировано
    attachment VARCHAR(255),
    deleted_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by INTEGER REFERENCES actors(id),
    updated_by INTEGER REFERENCES actors(id),
    
    CONSTRAINT chk_event_dates CHECK (start_date <= end_date OR end_date IS NULL)
);

COMMENT ON TABLE events IS 'События (мероприятия)';

-- ============================================
-- КЛУБЫ
-- ============================================
CREATE TABLE clubs (
    id SERIAL PRIMARY KEY,
    club_uuid UUID DEFAULT gen_random_uuid() UNIQUE,
    public_type_id SMALLINT NOT NULL REFERENCES public_types(id) DEFAULT 1,
    name VARCHAR(50) NOT NULL,
    description TEXT,
    direction_id INTEGER REFERENCES directions(id),
    director_id INTEGER NOT NULL REFERENCES actors(id),
    keywords TEXT[] DEFAULT '{}',
    deleted_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by INTEGER REFERENCES actors(id),
    updated_by INTEGER REFERENCES actors(id)
);

COMMENT ON TABLE clubs IS 'Клубы по интересам';

-- ============================================
-- ТВОРЧЕСКИЕ ЦЕНТРЫ
-- ============================================
CREATE TABLE creative_centers (
    id SERIAL PRIMARY KEY,
    name VARCHAR(200),
    locality_id INTEGER REFERENCES localities(id),
    level creative_center_level_enum NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE creative_centers IS 'Творческие центры';

-- ============================================
-- ПОДСОБЫТИЯ
-- ============================================
CREATE TABLE sub_events (
    id SERIAL PRIMARY KEY,
    sub_event_uuid UUID DEFAULT gen_random_uuid() UNIQUE,
    title VARCHAR(50) NOT NULL,
    description TEXT,
    project_id INTEGER REFERENCES projects(id) ON DELETE CASCADE,
    event_id INTEGER REFERENCES events(id) ON DELETE CASCADE,
    club_id INTEGER REFERENCES clubs(id) ON DELETE CASCADE,
    sub_event_status_id SMALLINT NOT NULL REFERENCES sub_event_statuses(id) DEFAULT 1,
    public_type_id SMALLINT NOT NULL REFERENCES public_types(id) DEFAULT 2,
    author_id INTEGER NOT NULL REFERENCES actors(id),
    start_date DATE,
    end_date DATE,
    start_time TIME,
    end_time TIME,
    keywords TEXT[] DEFAULT '{}',
    attachment VARCHAR(255),
    deleted_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_by INTEGER REFERENCES actors(id),
    
    CONSTRAINT chk_sub_event_parent_exclusive CHECK (
        (project_id IS NOT NULL AND event_id IS NULL AND club_id IS NULL) OR
        (project_id IS NULL AND event_id IS NOT NULL AND club_id IS NULL) OR
        (project_id IS NULL AND event_id IS NULL AND club_id IS NOT NULL)
    ),
    CONSTRAINT chk_sub_event_dates CHECK (start_date <= end_date OR end_date IS NULL)
);

COMMENT ON TABLE sub_events IS 'Подсобытия внутри проектов, событий и клубов';

-- ============================================
-- ГРУППЫ
-- ============================================
CREATE TABLE group_types (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    type VARCHAR(50) NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE groups (
    id SERIAL PRIMARY KEY,
    name VARCHAR(50) NOT NULL,
    group_type_id SMALLINT REFERENCES group_types(id),
    description TEXT,
    project_id INTEGER REFERENCES projects(id) ON DELETE CASCADE,
    event_id INTEGER REFERENCES events(id) ON DELETE CASCADE,
    deleted_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by INTEGER REFERENCES actors(id),
    updated_by INTEGER REFERENCES actors(id),
    
    CONSTRAINT chk_group_project_event CHECK (
        (project_id IS NOT NULL AND event_id IS NULL) OR
        (project_id IS NULL AND event_id IS NOT NULL)
    )
);

COMMENT ON TABLE groups IS 'Группы участников внутри проектов или событий';

-- ============================================
-- ФУНКЦИИ УЧАСТНИКОВ
-- ============================================
CREATE TABLE actor_functions (
    id SERIAL PRIMARY KEY,
    actor_id INTEGER NOT NULL REFERENCES actors(id) ON DELETE CASCADE,
    function_id INTEGER NOT NULL REFERENCES functions(id) ON DELETE CASCADE,
    function_level_id SMALLINT NOT NULL REFERENCES function_levels(id),
    priority INTEGER,
    is_active BOOLEAN DEFAULT TRUE,
    deleted_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by INTEGER REFERENCES actors(id),
    updated_by INTEGER REFERENCES actors(id)
);

COMMENT ON TABLE actor_functions IS 'Функции/компетенции участников с уровнями';

-- Частичный уникальный индекс для активных функций
CREATE UNIQUE INDEX idx_actor_functions_unique_active 
ON actor_functions(actor_id, function_id) 
WHERE is_active = TRUE AND deleted_at IS NULL;

-- ============================================
-- СВЯЗИ МЕЖДУ УЧАСТНИКАМИ И ПРОЕКТАМИ/СОБЫТИЯМИ
-- ============================================
CREATE TABLE actors_projects (
    actor_id INTEGER NOT NULL REFERENCES actors(id) ON DELETE CASCADE,
    project_id INTEGER NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
    role VARCHAR(100),
    is_active BOOLEAN DEFAULT TRUE,
    joined_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    left_at TIMESTAMPTZ,
    PRIMARY KEY (actor_id, project_id)
);

CREATE TABLE actors_events (
    actor_id INTEGER NOT NULL REFERENCES actors(id) ON DELETE CASCADE,
    event_id INTEGER NOT NULL REFERENCES events(id) ON DELETE CASCADE,
    role VARCHAR(100),
    joined_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (actor_id, event_id)
);

CREATE TABLE clubs_actors (
    club_id INTEGER NOT NULL REFERENCES clubs(id) ON DELETE CASCADE,
    actor_id INTEGER NOT NULL REFERENCES actors(id) ON DELETE CASCADE,
    is_activist BOOLEAN DEFAULT FALSE,
    joined_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (club_id, actor_id)
);

COMMENT ON COLUMN clubs_actors.is_activist IS 'Является ли участник активистом клуба';

-- ============================================
-- НАПРАВЛЕНИЯ УЧАСТНИКОВ
-- ============================================
CREATE TABLE actors_directions (
    actor_id INTEGER NOT NULL REFERENCES actors(id) ON DELETE CASCADE,
    direction_id INTEGER NOT NULL REFERENCES directions(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (actor_id, direction_id)
);

-- ============================================
-- ФУНКЦИИ НАПРАВЛЕНИЙ
-- ============================================
CREATE TABLE directions_functions (
    direction_id INTEGER NOT NULL REFERENCES directions(id) ON DELETE CASCADE,
    function_id INTEGER NOT NULL REFERENCES functions(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (direction_id, function_id)
);