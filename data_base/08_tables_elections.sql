-- ============================================
-- ФАЙЛ: 08_tables_elections.sql
-- НАЗНАЧЕНИЕ: Система выборов и статусов
-- ============================================

-- ============================================
-- ТИПЫ ВЫБОРНЫХ КАМПАНИЙ
-- ============================================
CREATE TABLE election_campaign_types (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    code VARCHAR(20) UNIQUE NOT NULL,
    name_ru VARCHAR(50) NOT NULL,
    name_en VARCHAR(50) NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE election_campaign_types IS 'Типы выборных кампаний';

-- ============================================
-- СТАТУСЫ ВЫБОРНЫХ КАМПАНИЙ
-- ============================================
CREATE TABLE election_campaign_statuses (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    code VARCHAR(20) UNIQUE NOT NULL,
    name_ru VARCHAR(50) NOT NULL,
    name_en VARCHAR(50) NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE election_campaign_statuses IS 'Статусы выборных кампаний';

-- ============================================
-- СТАТУСЫ УЧАСТИЯ В ВЫБОРАХ
-- ============================================
CREATE TABLE participation_statuses (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    code VARCHAR(20) UNIQUE NOT NULL,
    name_ru VARCHAR(50) NOT NULL,
    name_en VARCHAR(50) NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- РОЛИ В ВЫБОРАХ
-- ============================================
CREATE TABLE election_roles (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    code VARCHAR(20) UNIQUE NOT NULL,
    name_ru VARCHAR(50) NOT NULL,
    name_en VARCHAR(50) NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- ТИПЫ НАЗНАЧЕНИЙ
-- ============================================
CREATE TABLE appointment_types (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    code VARCHAR(20) UNIQUE NOT NULL,
    name_ru VARCHAR(50) NOT NULL,
    name_en VARCHAR(50) NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- ВЫБОРНЫЕ КАМПАНИИ
-- ============================================
CREATE TABLE election_campaigns (
    id BIGSERIAL PRIMARY KEY,
    campaign_uuid UUID DEFAULT gen_random_uuid() UNIQUE,
    campaign_type_id SMALLINT NOT NULL REFERENCES election_campaign_types(id),
    status_id SMALLINT NOT NULL REFERENCES election_campaign_statuses(id) DEFAULT 1,
    target_status_id SMALLINT NOT NULL REFERENCES actor_statuses(id),
    country_id INTEGER REFERENCES countries(id) ON DELETE SET NULL,
    region_id INTEGER REFERENCES regions(id) ON DELETE SET NULL,
    locality_id INTEGER REFERENCES localities(id) ON DELETE SET NULL,
    direction_id INTEGER REFERENCES directions(id) ON DELETE SET NULL,
    club_id INTEGER REFERENCES clubs(id) ON DELETE SET NULL,
    nomination_start_date DATE NOT NULL,
    nomination_end_date DATE NOT NULL,
    voting_start_date DATE NOT NULL,
    voting_end_date DATE NOT NULL,
    results_date DATE NOT NULL,
    min_voters_threshold INTEGER,
    min_candidates_threshold INTEGER DEFAULT 1,
    winner_actor_id INTEGER REFERENCES actors(id) ON DELETE SET NULL,
    total_voters INTEGER DEFAULT 0,
    total_votes INTEGER DEFAULT 0,
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    launched_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    created_by INTEGER REFERENCES actors(id),
    updated_by INTEGER REFERENCES actors(id)
);

COMMENT ON TABLE election_campaigns IS 'Избирательные кампании';

-- ============================================
-- УЧАСТНИКИ ВЫБОРОВ
-- ============================================
CREATE TABLE campaign_participants (
    id BIGSERIAL PRIMARY KEY,
    campaign_id BIGINT NOT NULL REFERENCES election_campaigns(id) ON DELETE CASCADE,
    actor_id INTEGER NOT NULL REFERENCES actors(id) ON DELETE CASCADE,
    role_id SMALLINT NOT NULL REFERENCES election_roles(id),
    participation_status_id SMALLINT NOT NULL REFERENCES participation_statuses(id) DEFAULT 1,
    is_eligible_candidate BOOLEAN DEFAULT FALSE,
    is_eligible_voter BOOLEAN DEFAULT FALSE,
    nominated_at TIMESTAMPTZ,
    approved_at TIMESTAMPTZ,
    notification_preferences JSONB DEFAULT '{"level1": true, "level2": true, "level3": true, "level4": true}',
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    
    UNIQUE(campaign_id, actor_id)
);

-- ============================================
-- ГОЛОСА
-- ============================================
CREATE TABLE votes (
    id BIGSERIAL PRIMARY KEY,
    campaign_id BIGINT NOT NULL REFERENCES election_campaigns(id) ON DELETE CASCADE,
    voter_actor_id INTEGER NOT NULL REFERENCES actors(id) ON DELETE CASCADE,
    candidate_actor_id INTEGER NOT NULL REFERENCES actors(id) ON DELETE CASCADE,
    vote_weight INTEGER DEFAULT 1,
    ip_address INET,
    user_agent TEXT,
    voted_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    
    UNIQUE(campaign_id, voter_actor_id)
);

-- ============================================
-- НАЗНАЧЕНИЯ СТАТУСОВ
-- ============================================
CREATE TABLE status_appointments (
    id BIGSERIAL PRIMARY KEY,
    appointment_uuid UUID DEFAULT gen_random_uuid() UNIQUE,
    target_actor_id INTEGER NOT NULL REFERENCES actors(id) ON DELETE CASCADE,
    status_id SMALLINT NOT NULL REFERENCES actor_statuses(id),
    appointment_type_id SMALLINT NOT NULL REFERENCES appointment_types(id),
    election_campaign_id BIGINT REFERENCES election_campaigns(id) ON DELETE SET NULL,
    appointed_by_actor_id INTEGER REFERENCES actors(id) ON DELETE SET NULL,
    appointment_date DATE NOT NULL DEFAULT CURRENT_DATE,
    effective_from_date DATE NOT NULL DEFAULT CURRENT_DATE,
    effective_to_date DATE,
    revocation_reason TEXT,
    revoked_at TIMESTAMPTZ,
    revoked_by_actor_id INTEGER REFERENCES actors(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL
);

COMMENT ON TABLE status_appointments IS 'Назначения статусов (результаты выборов)';

-- ============================================
-- ИСТОРИЯ СТАТУСОВ
-- ============================================
CREATE TABLE actor_status_history (
    id BIGSERIAL PRIMARY KEY,
    actor_id INTEGER NOT NULL REFERENCES actors(id) ON DELETE CASCADE,
    status_id SMALLINT NOT NULL REFERENCES actor_statuses(id),
    appointment_id BIGINT REFERENCES status_appointments(id) ON DELETE SET NULL,
    start_date DATE NOT NULL,
    end_date DATE,
    reason TEXT,
    changed_by_actor_id INTEGER REFERENCES actors(id) ON DELETE SET NULL,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL
);

-- ============================================
-- ТЕКУЩИЕ СТАТУСЫ
-- ============================================
CREATE TABLE actor_current_statuses (
    actor_id INTEGER PRIMARY KEY REFERENCES actors(id) ON DELETE CASCADE,
    status_id SMALLINT NOT NULL REFERENCES actor_statuses(id),
    appointment_id BIGINT REFERENCES status_appointments(id) ON DELETE SET NULL,
    since_date DATE NOT NULL DEFAULT CURRENT_DATE,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);