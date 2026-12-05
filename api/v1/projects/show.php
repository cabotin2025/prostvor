<?php
// api/v1/projects/show.php
require_once __DIR__ . '/../../../config/database.php';
require_once __DIR__ . '/../../../config/cors.php';
require_once __DIR__ . '/../../../config/jwt.php';

header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit();
}

try {
    $project_id = isset($_GET['id']) ? (int)$_GET['id'] : 0;
    
    if (!$project_id) {
        echo json_encode(['success' => false, 'message' => 'ID проекта не указан']);
        exit();
    }
    
    $pdo = getPDOConnection();
    
    // Проверяем существование проекта
    $checkStmt = $pdo->prepare("SELECT id FROM projects WHERE id = :id AND deleted_at IS NULL");
    $checkStmt->execute([':id' => $project_id]);
    if (!$checkStmt->fetch()) {
        echo json_encode(['success' => false, 'message' => 'Проект с ID ' . $project_id . ' не найден']);
        exit();
    }
    
    // Получаем детали проекта
    $stmt = $pdo->prepare("
        SELECT 
            p.id,
            p.project_uuid as uuid,
            p.title,
            p.full_title,
            p.description,
            p.start_date,
            p.end_date,
            p.start_time,
            p.end_time,
            p.project_status_id,
            ps.status as project_status,
            p.commercial_type_id,
            ct.type as commercial_type,
            p.public_type_id,
            pt.type as public_type,
            p.direction_id,
            d.name as direction_name,
            d.category as direction_category,
            p.locality_id,
            l.name_ru as locality_name,
            p.author_id,
            a.nickname as author_nickname,
            p.director_id,
            dir.nickname as director_nickname,
            p.project_tutor_id,
            tutor.nickname as tutor_nickname,
            p.keywords,
            p.created_at,
            p.updated_at
        FROM projects p
        LEFT JOIN project_statuses ps ON p.project_status_id = ps.id
        LEFT JOIN commercial_types ct ON p.commercial_type_id = ct.id
        LEFT JOIN public_types pt ON p.public_type_id = pt.id
        LEFT JOIN directions d ON p.direction_id = d.id
        LEFT JOIN localities l ON p.locality_id = l.id
        LEFT JOIN actors a ON p.author_id = a.id
        LEFT JOIN actors dir ON p.director_id = dir.id
        LEFT JOIN actors tutor ON p.project_tutor_id = tutor.id
        WHERE p.id = :id AND p.deleted_at IS NULL
    ");
    $stmt->execute([':id' => $project_id]);
    $project = $stmt->fetch(PDO::FETCH_ASSOC);
    
    if (!$project) {
        echo json_encode(['success' => false, 'message' => 'Проект не найден']);
        exit();
    }
    
    // Получаем финансовую информацию из кампаний сбора средств
    $campaignStmt = $pdo->prepare("
        SELECT 
            fc.id,
            fc.campaign_uuid,
            fc.title as campaign_title,
            fc.target_amount,
            fc.collected_amount,
            fc.spent_amount,
            fc.donor_count,
            fc.status as campaign_status,
            fc.start_date as campaign_start,
            fc.end_date as campaign_end,
            CASE 
                WHEN fc.target_amount > 0 THEN 
                    ROUND((fc.collected_amount / fc.target_amount) * 100, 2)
                ELSE 0 
            END as progress_percent
        FROM fundraising_campaigns fc
        LEFT JOIN entity_links el ON fc.owner_link_id = el.id
        LEFT JOIN entity_types et ON el.target_entity_type_id = et.id
        WHERE et.code = 'project' 
          AND el.target_entity_id = :id
          AND fc.status = 'active'
        ORDER BY fc.created_at DESC
        LIMIT 1
    ");
    $campaignStmt->execute([':id' => $project_id]);
    $campaign = $campaignStmt->fetch(PDO::FETCH_ASSOC);
    
    // Получаем требуемые функции проекта
    $functions = [];
    try {
        $funcStmt = $pdo->prepare("
            SELECT f.id, f.title as name, f.description
            FROM functions f
            JOIN directions_functions df ON f.id = df.function_id
            WHERE df.direction_id = :direction_id
            LIMIT 5
        ");
        $funcStmt->execute([':direction_id' => $project['direction_id']]);
        $functions = $funcStmt->fetchAll(PDO::FETCH_ASSOC);
    } catch (Exception $e) {
        // Таблица может не существовать
    }
    
    // Получаем требуемые ресурсы (из needs)
    $resources = [];
    try {
        $resStmt = $pdo->prepare("
            SELECT 
                n.id,
                nt.code as type,
                n.description as name,
                n.quantity,
                n.unit
            FROM needs n
            JOIN need_types nt ON n.need_type_id = nt.id
            WHERE n.owner_category_id = (SELECT id FROM need_owner_categories WHERE code = 'project')
              AND n.owner_id = :id
              AND n.status = 'active'
              AND n.deleted_at IS NULL
            LIMIT 10
        ");
        $resStmt->execute([':id' => $project_id]);
        $resources = $resStmt->fetchAll(PDO::FETCH_ASSOC);
    } catch (Exception $e) {
        // Таблица может не существовать
    }
    
    // Получаем участников проекта
    $participants = [];
    try {
        $partStmt = $pdo->prepare("
            SELECT 
                a.id as actor_id,
                a.nickname,
                a.actor_type_id,
                ap.role,
                ap.joined_at
            FROM actors a
            JOIN actors_projects ap ON a.id = ap.actor_id
            WHERE ap.project_id = :id AND a.deleted_at IS NULL AND ap.is_active = TRUE
            LIMIT 10
        ");
        $partStmt->execute([':id' => $project_id]);
        $participants = $partStmt->fetchAll(PDO::FETCH_ASSOC);
    } catch (Exception $e) {
        // Таблица может не существовать
    }
    
        // ============================================
    // ИДЕЯ-ОСНОВАНИЕ (через entity_links)
    // ============================================
    $idea = null;
    try {
        $ideaStmt = $pdo->prepare("
            SELECT i.id, i.title, i.open_part, i.closed_part
            FROM entity_links el
            JOIN ideas i ON el.target_entity_id = i.id
            WHERE el.link_type_id = (SELECT id FROM link_types WHERE code = 'project_based_on_idea')
              AND el.source_entity_type_id = (SELECT id FROM entity_types WHERE code = 'project')
              AND el.source_entity_id = :id
              AND el.deleted_at IS NULL
              AND i.deleted_at IS NULL
            LIMIT 1
        ");
        $ideaStmt->execute([':id' => $project_id]);
        $idea = $ideaStmt->fetch(PDO::FETCH_ASSOC) ?: null;
    } catch (Exception $e) {
        $idea = null;
    }

    // ============================================
    // ВЕРИФИКАЦИЯ ПРОЕКТА (через entity_links + link_type = 'verification')
    // ============================================
    $verification = [
        'platform'        => false,
        'project_tutor'   => false,
        'direction_tutor' => false,
        'tc_head'         => false
    ];
    try {
        $verStmt = $pdo->prepare("
            SELECT el.metadata
            FROM entity_links el
            WHERE el.link_type_id = (SELECT id FROM link_types WHERE code = 'verification')
              AND el.target_entity_type_id = (SELECT id FROM entity_types WHERE code = 'project')
              AND el.target_entity_id = :id
              AND el.deleted_at IS NULL
        ");
        $verStmt->execute([':id' => $project_id]);
        foreach ($verStmt->fetchAll(PDO::FETCH_ASSOC) as $row) {
            $meta = is_array($row['metadata'])
                ? $row['metadata']
                : json_decode($row['metadata'], true);
            $type = $meta['verification_type'] ?? null;
            if ($type && array_key_exists($type, $verification)) {
                $verification[$type] = !empty($meta['verified']);
            }
        }
    } catch (Exception $e) {
        // оставляем значения по умолчанию
    }

    // ============================================
    // ФИНАНСОВЫЕ ПОКАЗАТЕЛИ (target/collected)
    // ============================================
    $funds = ['required_funds' => 0, 'collected_funds' => 0];
    try {
        $fundsStmt = $pdo->prepare("
            SELECT fc.target_amount, fc.collected_amount
            FROM fundraising_campaigns fc
            JOIN entity_links el ON fc.owner_link_id = el.id
            WHERE el.target_entity_type_id = (SELECT id FROM entity_types WHERE code = 'project')
              AND el.target_entity_id = :id
              AND fc.status IN ('active','paused')
            ORDER BY fc.created_at DESC
            LIMIT 1
        ");
        $fundsStmt->execute([':id' => $project_id]);
        $f = $fundsStmt->fetch(PDO::FETCH_ASSOC);
        if ($f) {
            $funds['required_funds']  = (float)$f['target_amount'];
            $funds['collected_funds'] = (float)$f['collected_amount'];
        }
    } catch (Exception $e) {
        // оставляем нули
    }

    echo json_encode([
        'success'          => true,
        'data'             => $project,
        'campaign'         => $campaign,
        'functions'        => $functions,
        'resources'        => $resources,
        'participants'     => $participants,
        'idea'             => $idea,
        'verification'     => $verification,
        'required_funds'   => $funds['required_funds'],
        'collected_funds'  => $funds['collected_funds']
    ], JSON_UNESCAPED_UNICODE);
    
} catch (Exception $e) {
    http_response_code(400);
    echo json_encode([
        'success' => false,
        'message' => $e->getMessage()
    ], JSON_UNESCAPED_UNICODE);
}