-- ============================================
-- ФАЙЛ: 15_functions_elections.sql
-- НАЗНАЧЕНИЕ: Функции выборов
-- ============================================

-- ============================================
-- СОЗДАНИЕ ОСНОВНОЙ ВЫБОРНОЙ КАМПАНИИ
-- ============================================
CREATE OR REPLACE FUNCTION create_main_election_campaign(
    p_target_status_id SMALLINT,
    p_direction_id INTEGER DEFAULT NULL,
    p_country_id INTEGER DEFAULT NULL,
    p_region_id INTEGER DEFAULT NULL,
    p_locality_id INTEGER DEFAULT NULL
)
RETURNS UUID AS $$
DECLARE
    v_campaign_uuid UUID;
    v_current_year INTEGER;
    v_target_population INTEGER := 0;
    v_required_participants INTEGER := 0;
    v_campaign_type_id SMALLINT;
BEGIN
    v_current_year := EXTRACT(YEAR FROM CURRENT_DATE);
    
    -- Определяем тип кампании по статусу
    SELECT id INTO v_campaign_type_id
    FROM election_campaign_types
    WHERE code = 'main';
    
    -- Создаём кампанию
    INSERT INTO election_campaigns (
        campaign_type_id,
        status_id,
        target_status_id,
        direction_id,
        country_id,
        region_id,
        locality_id,
        nomination_start_date,
        nomination_end_date,
        voting_start_date,
        voting_end_date,
        results_date,
        created_at
    ) VALUES (
        v_campaign_type_id,
        (SELECT id FROM election_campaign_statuses WHERE code = 'draft'),
        p_target_status_id,
        p_direction_id,
        p_country_id,
        p_region_id,
        p_locality_id,
        make_date(v_current_year, 1, 15),
        make_date(v_current_year, 1, 31),
        make_date(v_current_year, 2, 1),
        make_date(v_current_year, 2, 20),
        make_date(v_current_year, 3, 1)
    ) RETURNING campaign_uuid INTO v_campaign_uuid;
    
    -- Отправляем задачу в очередь для уведомлений
    PERFORM enqueue_job(
        'send_notification',
        jsonb_build_object(
            'type', 'election_created',
            'campaign_uuid', v_campaign_uuid
        )
    );
    
    RETURN v_campaign_uuid;
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- ГОЛОСОВАНИЕ
-- ============================================
CREATE OR REPLACE FUNCTION cast_vote(
    p_campaign_uuid UUID,
    p_voter_actor_id INTEGER,
    p_candidate_actor_id INTEGER
)
RETURNS BOOLEAN AS $$
DECLARE
    v_campaign_id BIGINT;
    v_campaign RECORD;
    v_voter_participant_id BIGINT;
BEGIN
    -- Получаем данные кампании
    SELECT 
        ec.id,
        ec.voting_start_date,
        ec.voting_end_date,
        ecs.code as status_code
    INTO v_campaign_id, v_campaign.voting_start_date, v_campaign.voting_end_date, v_campaign.status_code
    FROM election_campaigns ec
    JOIN election_campaign_statuses ecs ON ec.status_id = ecs.id
    WHERE ec.campaign_uuid = p_campaign_uuid;
    
    -- Проверяем статус и даты
    IF v_campaign.status_code != 'voting' THEN
        RAISE EXCEPTION 'Голосование по этой кампании не активно';
    END IF;
    
    IF CURRENT_DATE < v_campaign.voting_start_date OR CURRENT_DATE > v_campaign.voting_end_date THEN
        RAISE EXCEPTION 'Голосование не проводится в текущую дату';
    END IF;
    
    -- Проверяем, что голосующий является выборщиком
    SELECT id INTO v_voter_participant_id
    FROM campaign_participants
    WHERE campaign_id = v_campaign_id 
      AND actor_id = p_voter_actor_id
      AND role_id = (SELECT id FROM election_roles WHERE code = 'voter');
    
    IF NOT FOUND THEN
        RAISE EXCEPTION 'У вас нет права голоса в этой кампании';
    END IF;
    
    -- Сохраняем голос
    INSERT INTO votes (
        campaign_id,
        voter_actor_id,
        candidate_actor_id
    ) VALUES (
        v_campaign_id,
        p_voter_actor_id,
        p_candidate_actor_id
    ) ON CONFLICT (campaign_id, voter_actor_id) 
      DO UPDATE SET candidate_actor_id = EXCLUDED.candidate_actor_id,
                    voted_at = CURRENT_TIMESTAMP;
    
    RETURN TRUE;
END;
$$ LANGUAGE plpgsql;

-- ============================================
-- ОПРЕДЕЛЕНИЕ ПОБЕДИТЕЛЯ
-- ============================================
CREATE OR REPLACE FUNCTION determine_winner(
    p_campaign_uuid UUID
)
RETURNS INTEGER AS $$
DECLARE
    v_campaign_id BIGINT;
    v_campaign RECORD;
    v_winner_id INTEGER;
    v_tie_count INTEGER;
    v_max_votes BIGINT;
    v_by_election_uuid UUID;
BEGIN
    SELECT id, target_status_id INTO v_campaign_id, v_campaign.target_status_id
    FROM election_campaigns 
    WHERE campaign_uuid = p_campaign_uuid;
    
    -- Получаем максимальное количество голосов
    SELECT MAX(vote_count) INTO v_max_votes
    FROM (
        SELECT COUNT(*) as vote_count
        FROM votes
        WHERE campaign_id = v_campaign_id
        GROUP BY candidate_actor_id
    ) sub;
    
    -- Проверяем, есть ли кандидаты с таким количеством голосов
    SELECT COUNT(*) INTO v_tie_count
    FROM (
        SELECT candidate_actor_id, COUNT(*) as vote_count
        FROM votes
        WHERE campaign_id = v_campaign_id
        GROUP BY candidate_actor_id
        HAVING COUNT(*) = v_max_votes
    ) sub;
    
    -- Если ничья и больше одного кандидата - создаём довыборы
    IF v_tie_count > 1 AND v_max_votes > 0 THEN
        -- Создаём довыборы
        INSERT INTO election_campaigns (
            campaign_type_id,
            status_id,
            target_status_id,
            direction_id,
            country_id,
            region_id,
            locality_id,
            club_id,
            nomination_start_date,
            nomination_end_date,
            voting_start_date,
            voting_end_date,
            results_date,
            metadata
        )
        SELECT 
            (SELECT id FROM election_campaign_types WHERE code = 'by_election'),
            (SELECT id FROM election_campaign_statuses WHERE code = 'draft'),
            target_status_id,
            direction_id,
            country_id,
            region_id,
            locality_id,
            club_id,
            CURRENT_DATE,
            CURRENT_DATE + 4,
            CURRENT_DATE + 5,
            CURRENT_DATE + 9,
            CURRENT_DATE + 14,
            jsonb_build_object('parent_campaign', campaign_uuid::TEXT)
        FROM election_campaigns
        WHERE id = v_campaign_id
        RETURNING campaign_uuid INTO v_by_election_uuid;
        
        -- Добавляем кандидатов в довыборы
        INSERT INTO campaign_participants (campaign_id, actor_id, role_id, participation_status_id)
        SELECT 
            (SELECT id FROM election_campaigns WHERE campaign_uuid = v_by_election_uuid),
            candidate_actor_id,
            (SELECT id FROM election_roles WHERE code = 'candidate'),
            (SELECT id FROM participation_statuses WHERE code = 'active')
        FROM (
            SELECT candidate_actor_id, COUNT(*) as vote_count
            FROM votes
            WHERE campaign_id = v_campaign_id
            GROUP BY candidate_actor_id
            HAVING COUNT(*) = v_max_votes
        ) sub;
        
        UPDATE election_campaigns
        SET status_id = (SELECT id FROM election_campaign_statuses WHERE code = 'counting')
        WHERE id = v_campaign_id;
        
        RETURN NULL;
    END IF;
    
    -- Определяем победителя
    SELECT candidate_actor_id INTO v_winner_id
    FROM (
        SELECT candidate_actor_id, COUNT(*) as vote_count
        FROM votes
        WHERE campaign_id = v_campaign_id
        GROUP BY candidate_actor_id
        ORDER BY vote_count DESC
        LIMIT 1
    ) sub;
    
    -- Обновляем кампанию
    UPDATE election_campaigns
    SET winner_actor_id = v_winner_id,
        total_voters = (SELECT COUNT(DISTINCT voter_actor_id) FROM votes WHERE campaign_id = v_campaign_id),
        total_votes = (SELECT COUNT(*) FROM votes WHERE campaign_id = v_campaign_id),
        status_id = (SELECT id FROM election_campaign_statuses WHERE code = 'completed'),
        completed_at = CURRENT_TIMESTAMP
    WHERE id = v_campaign_id;
    
    -- Создаём назначение статуса
    INSERT INTO status_appointments (
        target_actor_id,
        status_id,
        appointment_type_id,
        election_campaign_id,
        effective_from_date
    ) VALUES (
        v_winner_id,
        v_campaign.target_status_id,
        (SELECT id FROM appointment_types WHERE code = 'election'),
        v_campaign_id,
        (SELECT results_date FROM election_campaigns WHERE id = v_campaign_id)
    );
    
    -- Обновляем текущий статус
    INSERT INTO actor_current_statuses (actor_id, status_id)
    VALUES (v_winner_id, v_campaign.target_status_id)
    ON CONFLICT (actor_id) 
    DO UPDATE SET status_id = EXCLUDED.status_id,
                  since_date = EXCLUDED.effective_from_date;
    
    -- Асинхронно отправляем уведомления
    PERFORM enqueue_job(
        'send_notification',
        jsonb_build_object(
            'type', 'election_results',
            'campaign_uuid', p_campaign_uuid,
            'winner_id', v_winner_id
        )
    );
    
    RETURN v_winner_id;
END;
$$ LANGUAGE plpgsql;