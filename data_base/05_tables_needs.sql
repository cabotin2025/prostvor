-- ============================================
-- ФАЙЛ: 05_tables_needs.sql
-- НАЗНАЧЕНИЕ: Единая система потребностей
-- ============================================

-- ============================================
-- ТИПЫ ПОТРЕБНОСТЕЙ
-- ============================================
CREATE TABLE need_types (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    code VARCHAR(30) UNIQUE NOT NULL,
    category VARCHAR(30) NOT NULL,
    name_ru VARCHAR(100),
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

COMMENT ON TABLE need_types IS 'Типы потребностей';

-- ============================================
-- КАТЕГОРИИ ВЛАДЕЛЬЦЕВ ПОТРЕБНОСТЕЙ
-- ============================================
CREATE TABLE need_owner_categories (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    code VARCHAR(30) UNIQUE NOT NULL,
    name_ru VARCHAR(100),
    description TEXT
);

-- ============================================
-- ЕДИНАЯ ТАБЛИЦА ПОТРЕБНОСТЕЙ
-- ============================================
CREATE TABLE needs (
    id BIGINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    need_uuid UUID DEFAULT gen_random_uuid() UNIQUE,
    need_type_id SMALLINT NOT NULL REFERENCES need_types(id),
    owner_category_id SMALLINT NOT NULL REFERENCES need_owner_categories(id),
    owner_id BIGINT NOT NULL,
    function_id INTEGER REFERENCES functions(id),
    matresource_type_id INTEGER REFERENCES matresource_types(id),
    finresource_type_id SMALLINT REFERENCES finresource_types(id),
    venue_type_id SMALLINT REFERENCES venue_types(id),
    service_type VARCHAR(100),
    quantity DECIMAL,
    unit VARCHAR(50),
    amount positive_decimal,
    currency_id SMALLINT REFERENCES currency(id),
    start_date DATE,
    end_date DATE,
    needed_by_date DATE,
    status VARCHAR(20) DEFAULT 'active' CHECK (status IN ('active', 'partial', 'fulfilled', 'cancelled')),
    priority INTEGER DEFAULT 5,
    is_critical BOOLEAN DEFAULT FALSE,
    description TEXT,
    metadata JSONB DEFAULT '{}',
    deleted_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP NOT NULL,
    created_by INTEGER REFERENCES actors(id),
    updated_by INTEGER REFERENCES actors(id),
    
    -- Убрана проверка needed_by_date >= CURRENT_DATE, перенесена в приложение
    CONSTRAINT chk_need_dates CHECK (
        (end_date IS NULL OR start_date <= end_date)
    )
);

COMMENT ON TABLE needs IS 'Единая таблица всех потребностей';

CREATE INDEX idx_needs_owner ON needs(owner_category_id, owner_id, status);
CREATE INDEX idx_needs_type_status ON needs(need_type_id, status);
CREATE INDEX idx_needs_critical ON needs(owner_id) WHERE is_critical AND status = 'active';
CREATE INDEX idx_needs_dates ON needs(start_date, end_date) WHERE start_date IS NOT NULL;

-- ============================================
-- СВЯЗЬ ПОТРЕБНОСТЕЙ С КОНКРЕТНЫМИ РЕСУРСАМИ
-- ============================================
CREATE TABLE need_resources (
    need_id BIGINT NOT NULL REFERENCES needs(id) ON DELETE CASCADE,
    entity_type_id SMALLINT NOT NULL REFERENCES entity_types(id),
    entity_id BIGINT NOT NULL,
    quantity_used DECIMAL,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (need_id, entity_type_id, entity_id)
);

COMMENT ON TABLE need_resources IS 'Связь потребностей с конкретными ресурсами';

-- ============================================
-- ТИПЫ ЗАПРОСОВ
-- ============================================
CREATE TABLE request_types (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    type VARCHAR(50) NOT NULL,
    description TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- СТАТУСЫ ЗАПРОСОВ
-- ============================================
CREATE TABLE request_statuses (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    status VARCHAR(50) NOT NULL,
    description TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- ЗАПРОСЫ
-- ============================================
CREATE TABLE requests (
    id SERIAL PRIMARY KEY,
    request_uuid UUID DEFAULT gen_random_uuid() UNIQUE,
    requester_id INTEGER NOT NULL REFERENCES actors(id) ON DELETE CASCADE,
    request_type_id SMALLINT NOT NULL REFERENCES request_types(id),
    request_status_id SMALLINT NOT NULL REFERENCES request_statuses(id) DEFAULT 1,
    need_id BIGINT REFERENCES needs(id) ON DELETE SET NULL,
    project_id INTEGER REFERENCES projects(id) ON DELETE CASCADE,
    event_id INTEGER REFERENCES events(id) ON DELETE CASCADE,
    desired_start_date DATE,
    desired_end_date DATE,
    desired_start_time TIME,
    desired_end_time TIME,
    locality_id INTEGER REFERENCES localities(id),
    is_global BOOLEAN DEFAULT FALSE,
    urgency_level urgency_level_enum DEFAULT 'normal',
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    submitted_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    
    CONSTRAINT chk_request_entity CHECK (
        (project_id IS NOT NULL AND event_id IS NULL) OR
        (project_id IS NULL AND event_id IS NOT NULL) OR
        (project_id IS NULL AND event_id IS NULL)
    ),
    CONSTRAINT chk_request_dates CHECK (
        (desired_start_date <= desired_end_date) OR (desired_end_date IS NULL)
    )
);

COMMENT ON TABLE requests IS 'Запросы на ресурсы, услуги, функции';

CREATE INDEX idx_requests_requester ON requests(requester_id);
CREATE INDEX idx_requests_status ON requests(request_status_id);
CREATE INDEX idx_requests_need ON requests(need_id);
CREATE INDEX idx_requests_metadata ON requests USING GIN (metadata);

-- ============================================
-- ТИПЫ ПРЕДЛОЖЕНИЙ
-- ============================================
CREATE TABLE offer_types (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    type VARCHAR(50) NOT NULL,
    description TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- СТАТУСЫ ПРЕДЛОЖЕНИЙ
-- ============================================
CREATE TABLE offer_statuses (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    status VARCHAR(50) NOT NULL,
    description TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- УСЛОВИЯ ПРЕДЛОЖЕНИЙ
-- ============================================
CREATE TABLE offering_terms (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    code VARCHAR(20) NOT NULL UNIQUE,
    name VARCHAR(50) NOT NULL,
    description TEXT,
    is_paid BOOLEAN NOT NULL,
    is_temporary BOOLEAN NOT NULL
);

-- ============================================
-- ПРЕДЛОЖЕНИЯ
-- ============================================
CREATE TABLE offers (
    id SERIAL PRIMARY KEY,
    offer_uuid UUID DEFAULT gen_random_uuid() UNIQUE,
    offerer_id INTEGER NOT NULL REFERENCES actors(id) ON DELETE CASCADE,
    offer_type_id SMALLINT NOT NULL REFERENCES offer_types(id),
    offer_status_id SMALLINT NOT NULL REFERENCES offer_statuses(id) DEFAULT 1,
    resource_link_id BIGINT REFERENCES entity_links(id) ON DELETE SET NULL,
    offering_term_id SMALLINT REFERENCES offering_terms(id),
    quantity_available NUMERIC,
    cost positive_decimal,
    currency_id SMALLINT REFERENCES currency(id),
    availability_start_date DATE,
    availability_end_date DATE,
    availability_start_time TIME,
    availability_end_time TIME,
    special_terms TEXT,
    locality_id INTEGER REFERENCES localities(id),
    is_global BOOLEAN DEFAULT FALSE,
    expires_at TIMESTAMPTZ DEFAULT (CURRENT_TIMESTAMP + INTERVAL '90 days'),
    views_count INTEGER DEFAULT 0,
    response_count INTEGER DEFAULT 0,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    
    CONSTRAINT chk_availability_dates CHECK (
        (availability_start_date <= availability_end_date) OR (availability_end_date IS NULL)
    )
);

COMMENT ON TABLE offers IS 'Предложения ресурсов, услуг, функций';

-- ============================================
-- СТАТУСЫ ПЕРЕГОВОРОВ
-- ============================================
CREATE TABLE negotiation_statuses (
    id SMALLINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    status VARCHAR(50) NOT NULL,
    description TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP
);

-- ============================================
-- ПЕРЕГОВОРЫ
-- ============================================
CREATE TABLE negotiations (
    id SERIAL PRIMARY KEY,
    negotiation_uuid UUID DEFAULT gen_random_uuid() UNIQUE,
    request_id INTEGER REFERENCES requests(id) ON DELETE CASCADE,
    offer_id INTEGER REFERENCES offers(id) ON DELETE CASCADE,
    initiator_id INTEGER NOT NULL REFERENCES actors(id) ON DELETE CASCADE,
    counterparty_id INTEGER NOT NULL REFERENCES actors(id) ON DELETE CASCADE,
    negotiation_status_id SMALLINT NOT NULL REFERENCES negotiation_statuses(id) DEFAULT 1,
    proposed_terms TEXT,
    proposed_cost positive_decimal,
    proposed_currency_id SMALLINT REFERENCES currency(id),
    proposed_start_date DATE,
    proposed_end_date DATE,
    initiator_approval BOOLEAN DEFAULT FALSE,
    counterparty_approval BOOLEAN DEFAULT FALSE,
    result VARCHAR(20) CHECK (result IN ('accepted', 'rejected', 'counteroffer', 'expired', 'cancelled')),
    message_ids BIGINT[] DEFAULT '{}',
    metadata JSONB DEFAULT '{}',
    deadline TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    last_message_at TIMESTAMPTZ,
    
    CONSTRAINT chk_negotiation_source CHECK (
        (request_id IS NOT NULL AND offer_id IS NULL) OR
        (request_id IS NULL AND offer_id IS NOT NULL) OR
        (request_id IS NOT NULL AND offer_id IS NOT NULL)
    )
);

COMMENT ON TABLE negotiations IS 'Переговоры между участниками';

-- ============================================
-- КОНТРАКТЫ
-- ============================================
CREATE TABLE contracts (
    id SERIAL PRIMARY KEY,
    contract_uuid UUID DEFAULT gen_random_uuid() UNIQUE,
    negotiation_id INTEGER NOT NULL UNIQUE REFERENCES negotiations(id) ON DELETE RESTRICT,
    agreement_title VARCHAR(200) NOT NULL,
    agreement_summary TEXT,
    agreement_type VARCHAR(50) NOT NULL CHECK (
        agreement_type IN ('resource', 'service', 'function', 'status', 'idea')
    ),
    party_a_id INTEGER NOT NULL REFERENCES actors(id) ON DELETE CASCADE,
    party_b_id INTEGER NOT NULL REFERENCES actors(id) ON DELETE CASCADE,
    agreed_terms TEXT,
    agreed_cost positive_decimal,
    agreed_currency_id SMALLINT REFERENCES currency(id),
    agreed_start_date DATE,
    agreed_end_date DATE,
    fulfillment_status VARCHAR(20) DEFAULT 'in_progress' CHECK (
        fulfillment_status IN ('in_progress', 'completed', 'cancelled')
    ),
    created_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ DEFAULT CURRENT_TIMESTAMP,
    
    CONSTRAINT chk_parties_different CHECK (party_a_id != party_b_id),
    CONSTRAINT chk_contract_dates CHECK (
        (agreed_start_date <= agreed_end_date) OR (agreed_end_date IS NULL)
    )
);

COMMENT ON TABLE contracts IS 'Контракты, заключенные по результатам переговоров';