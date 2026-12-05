-- ============================================
-- ФАЙЛ: 11_indexes.sql (ИСПРАВЛЕННЫЙ)
-- НАЗНАЧЕНИЕ: Все индексы
-- ============================================

-- Индексы для акторов
CREATE INDEX IF NOT EXISTS idx_actors_nickname ON actors(nickname);
CREATE INDEX IF NOT EXISTS idx_actors_type ON actors(actor_type_id);
CREATE INDEX IF NOT EXISTS idx_actors_geom ON actors USING GIST(geom) WHERE geom IS NOT NULL;

-- Индексы для проектов
CREATE INDEX IF NOT EXISTS idx_projects_title ON projects(title);
CREATE INDEX IF NOT EXISTS idx_projects_status ON projects(project_status_id);
CREATE INDEX IF NOT EXISTS idx_projects_author ON projects(author_id);
CREATE INDEX IF NOT EXISTS idx_projects_direction ON projects(direction_id);
CREATE INDEX IF NOT EXISTS idx_projects_locality ON projects(locality_id);
CREATE INDEX IF NOT EXISTS idx_projects_dates ON projects(start_date, end_date);
CREATE INDEX IF NOT EXISTS idx_projects_geom ON projects USING GIST(geom) WHERE geom IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_projects_fts ON projects USING GIN(to_tsvector('russian', title || ' ' || COALESCE(description, '')));

-- Индексы для событий
CREATE INDEX IF NOT EXISTS idx_events_title ON events(title);
CREATE INDEX IF NOT EXISTS idx_events_status ON events(event_status_id);
CREATE INDEX IF NOT EXISTS idx_events_dates ON events(start_date, end_date);
CREATE INDEX IF NOT EXISTS idx_events_author ON events(author_id);
CREATE INDEX IF NOT EXISTS idx_events_locality ON events(locality_id);
CREATE INDEX IF NOT EXISTS idx_events_geom ON events USING GIST(geom) WHERE geom IS NOT NULL;

-- Индексы для подсобытий
CREATE INDEX IF NOT EXISTS idx_sub_events_project ON sub_events(project_id) WHERE project_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_sub_events_event ON sub_events(event_id) WHERE event_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_sub_events_club ON sub_events(club_id) WHERE club_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_sub_events_dates ON sub_events(start_date, end_date);
CREATE INDEX IF NOT EXISTS idx_sub_events_author ON sub_events(author_id);
CREATE INDEX IF NOT EXISTS idx_sub_events_status ON sub_events(sub_event_status_id);

-- GIN индексы для полнотекстового поиска
CREATE INDEX IF NOT EXISTS idx_actors_keywords ON actors USING GIN(keywords);
CREATE INDEX IF NOT EXISTS idx_projects_keywords ON projects USING GIN(keywords);
CREATE INDEX IF NOT EXISTS idx_events_keywords ON events USING GIN(keywords);
CREATE INDEX IF NOT EXISTS idx_venues_keywords ON venues USING GIN(keywords);
CREATE INDEX IF NOT EXISTS idx_matresources_keywords ON matresources USING GIN(keywords);
CREATE INDEX IF NOT EXISTS idx_finresources_keywords ON finresources USING GIN(keywords);
CREATE INDEX IF NOT EXISTS idx_services_keywords ON services USING GIN(keywords);
CREATE INDEX IF NOT EXISTS idx_ideas_keywords ON ideas USING GIN(keywords);
CREATE INDEX IF NOT EXISTS idx_topics_keywords ON topics USING GIN(keywords);

-- Индексы для потребностей
CREATE INDEX IF NOT EXISTS idx_needs_owner ON needs(owner_category_id, owner_id, status);
CREATE INDEX IF NOT EXISTS idx_needs_type ON needs(need_type_id, status);
CREATE INDEX IF NOT EXISTS idx_needs_critical ON needs(owner_id) WHERE is_critical AND status = 'active';
CREATE INDEX IF NOT EXISTS idx_needs_dates ON needs(start_date, end_date) WHERE start_date IS NOT NULL;

-- Индексы для запросов
CREATE INDEX IF NOT EXISTS idx_requests_requester ON requests(requester_id);
CREATE INDEX IF NOT EXISTS idx_requests_status ON requests(request_status_id);
CREATE INDEX IF NOT EXISTS idx_requests_need ON requests(need_id);
CREATE INDEX IF NOT EXISTS idx_requests_metadata ON requests USING GIN(metadata);
CREATE INDEX IF NOT EXISTS idx_requests_urgency ON requests(urgency_level, created_at DESC);

-- Индексы для предложений
CREATE INDEX IF NOT EXISTS idx_offers_offerer ON offers(offerer_id);
CREATE INDEX IF NOT EXISTS idx_offers_status ON offers(offer_status_id);
CREATE INDEX IF NOT EXISTS idx_offers_expires ON offers(expires_at) WHERE offer_status_id = 1;
CREATE INDEX IF NOT EXISTS idx_offers_locality ON offers(locality_id) WHERE locality_id IS NOT NULL;

-- Индексы для переговоров
CREATE INDEX IF NOT EXISTS idx_negotiations_request ON negotiations(request_id) WHERE request_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_negotiations_offer ON negotiations(offer_id) WHERE offer_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_negotiations_status ON negotiations(negotiation_status_id);
CREATE INDEX IF NOT EXISTS idx_negotiations_parties ON negotiations(initiator_id, counterparty_id);

-- Индексы для контрактов
CREATE INDEX IF NOT EXISTS idx_contracts_negotiation ON contracts(negotiation_id);
CREATE INDEX IF NOT EXISTS idx_contracts_parties ON contracts(party_a_id, party_b_id);
CREATE INDEX IF NOT EXISTS idx_contracts_fulfillment ON contracts(fulfillment_status);

-- Индексы для финансов
CREATE INDEX IF NOT EXISTS idx_accounts_number ON accounts(number);
CREATE INDEX IF NOT EXISTS idx_accounts_type ON accounts(type_id, status);
CREATE INDEX IF NOT EXISTS idx_accounts_currency ON accounts(currency_id);
CREATE INDEX IF NOT EXISTS idx_account_owners_entity ON account_owners(entity_type_id, entity_id);

-- Индексы для транзакций
CREATE INDEX IF NOT EXISTS idx_transactions_uuid ON transactions(transaction_uuid);
CREATE INDEX IF NOT EXISTS idx_transactions_date ON transactions(effective_date);
CREATE INDEX IF NOT EXISTS idx_transactions_created ON transactions(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_transactions_created_brin ON transactions USING BRIN(created_at);

-- Индексы для пожертвований
CREATE INDEX IF NOT EXISTS idx_donations_donor ON donations(donor_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_donations_campaign ON donations(campaign_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_donations_recurring ON donations(is_recurring, next_payment_date) WHERE is_recurring = TRUE;

-- Индексы для выборов
CREATE INDEX IF NOT EXISTS idx_election_campaigns_status ON election_campaigns(status_id);
CREATE INDEX IF NOT EXISTS idx_election_campaigns_dates ON election_campaigns(voting_start_date, voting_end_date);
CREATE INDEX IF NOT EXISTS idx_campaign_participants_campaign ON campaign_participants(campaign_id);
CREATE INDEX IF NOT EXISTS idx_campaign_participants_actor ON campaign_participants(actor_id);
CREATE INDEX IF NOT EXISTS idx_votes_campaign ON votes(campaign_id, candidate_actor_id);

-- Индексы для очереди задач
CREATE INDEX IF NOT EXISTS idx_async_jobs_pending ON async_jobs(status, scheduled_for, priority) WHERE status = 'pending';
CREATE INDEX IF NOT EXISTS idx_async_jobs_type ON async_jobs(job_type, status);
CREATE INDEX IF NOT EXISTS idx_async_jobs_created_brin ON async_jobs USING BRIN(created_at);

-- ============================================
-- ИНДЕКСЫ ДЛЯ ТАБЛИЦ ИЗ ДРУГИХ ФАЙЛОВ
-- ============================================

-- Индексы для venues
CREATE INDEX IF NOT EXISTS idx_venues_type ON venues(venue_type_id);
CREATE INDEX IF NOT EXISTS idx_venues_locality ON venues(locality_id);

-- Индексы для matresources
CREATE INDEX IF NOT EXISTS idx_matresources_type ON matresources(matresource_type_id);
CREATE INDEX IF NOT EXISTS idx_matresources_locality ON matresources(locality_id);

-- Индексы для finresources
CREATE INDEX IF NOT EXISTS idx_finresources_type ON finresources(finresource_type_id);
CREATE INDEX IF NOT EXISTS idx_finresources_source ON finresources(funding_source_id);
CREATE INDEX IF NOT EXISTS idx_finresources_dates ON finresources(availability_start_date, availability_end_date);
CREATE INDEX IF NOT EXISTS idx_finresources_recurring ON finresources(is_recurring) WHERE is_recurring = TRUE;
CREATE INDEX IF NOT EXISTS idx_finresources_geom ON finresources USING GIST (geom) WHERE geom IS NOT NULL;

-- Индексы для services
CREATE INDEX IF NOT EXISTS idx_services_commercial ON services(commercial_type_id);
CREATE INDEX IF NOT EXISTS idx_services_locality ON services(locality_id);

-- Индексы для ideas
CREATE INDEX IF NOT EXISTS idx_ideas_author ON ideas(author_id);
CREATE INDEX IF NOT EXISTS idx_ideas_public ON ideas(public_type_id);

-- Индексы для topics
CREATE INDEX IF NOT EXISTS idx_topics_author ON topics(author_id);
CREATE INDEX IF NOT EXISTS idx_topics_public ON topics(public_type_id);

-- ============================================
-- УНИКАЛЬНЫЕ ИНДЕКСЫ
-- ============================================

-- Уникальный индекс для активных функций участников
CREATE UNIQUE INDEX IF NOT EXISTS idx_actor_functions_unique_active 
ON actor_functions(actor_id, function_id) 
WHERE is_active = TRUE AND deleted_at IS NULL;

-- ============================================
-- ИНДЕКСЫ ДЛЯ ВНЕШНИХ КЛЮЧЕЙ
-- ============================================

-- actors_projects
CREATE INDEX IF NOT EXISTS idx_actors_projects_project ON actors_projects(project_id);
CREATE INDEX IF NOT EXISTS idx_actors_projects_actor ON actors_projects(actor_id) WHERE is_active = TRUE;

-- actors_events
CREATE INDEX IF NOT EXISTS idx_actors_events_event ON actors_events(event_id);
CREATE INDEX IF NOT EXISTS idx_actors_events_actor ON actors_events(actor_id);

-- clubs_actors
CREATE INDEX IF NOT EXISTS idx_clubs_actors_club ON clubs_actors(club_id);
CREATE INDEX IF NOT EXISTS idx_clubs_actors_actor ON clubs_actors(actor_id);
CREATE INDEX IF NOT EXISTS idx_clubs_actors_activist ON clubs_actors(club_id) WHERE is_activist = TRUE;

-- actor_functions
CREATE INDEX IF NOT EXISTS idx_actor_functions_actor ON actor_functions(actor_id, is_active);
CREATE INDEX IF NOT EXISTS idx_actor_functions_function ON actor_functions(function_id);

-- ============================================
-- СОСТАВНЫЕ ИНДЕКСЫ ДЛЯ ЧАСТЫХ ЗАПРОСОВ
-- ============================================

-- Проекты
CREATE INDEX IF NOT EXISTS idx_projects_author_status ON projects(author_id, project_status_id);
CREATE INDEX IF NOT EXISTS idx_projects_direction_status ON projects(direction_id, project_status_id);

-- События
CREATE INDEX IF NOT EXISTS idx_events_author_status ON events(author_id, event_status_id);
CREATE INDEX IF NOT EXISTS idx_events_dates_status ON events(start_date, end_date, event_status_id);

-- Запросы
CREATE INDEX IF NOT EXISTS idx_requests_requester_type ON requests(requester_id, request_type_id);
CREATE INDEX IF NOT EXISTS idx_requests_project_status ON requests(project_id, request_status_id) WHERE project_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_requests_event_status ON requests(event_id, request_status_id) WHERE event_id IS NOT NULL;