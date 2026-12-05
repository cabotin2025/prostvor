<?php
// api/v1/ideas/show.php
require_once __DIR__ . '/../../../config/database.php';
require_once __DIR__ . '/../../../config/cors.php';
require_once __DIR__ . '/../../../config/jwt.php';

header('Content-Type: application/json');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit();
}

try {
    $pdo = getPDOConnection();
    $idea_id = isset($_GET['id']) ? (int)$_GET['id'] : 0;
    
    if (!$idea_id) {
        echo json_encode(['success' => false, 'message' => 'ID идеи не указан']);
        exit();
    }
    
    $headers = getallheaders();
    $token = null;
    $current_user_id = null;
    $has_contract = false;
    
    if (isset($headers['Authorization'])) {
        if (preg_match('/Bearer\s+(\S+)/', $headers['Authorization'], $matches)) {
            $token = $matches[1];
            try {
                $decoded = JWT::decode($token);
                $current_user_id = $decoded->user_id;
                
                // Проверяем наличие договора для доступа к закрытой части
                $contractStmt = $pdo->prepare("
                    SELECT COUNT(*) FROM contracts c
                    WHERE (c.party_a_id = :user_id OR c.party_b_id = :user_id)
                      AND c.fulfillment_status = 'in_progress'
                ");
                $contractStmt->execute([':user_id' => $current_user_id]);
                $has_contract = $contractStmt->fetchColumn() > 0;
            } catch (Exception $e) {}
        }
    }
    
    // Получаем детали идеи
    $stmt = $pdo->prepare("
        SELECT 
            i.id,
            i.idea_uuid,
            i.title,
            i.open_part,
            i.closed_part,
            i.detail_description,
            i.commercial_type_id,
            ct.type as commercial_type,
            i.public_type_id,
            pt.type as public_type,
            i.keywords,
            i.created_at,
            a.id as author_id,
            a.nickname as author_nickname,
            a.actor_type_id as author_type,
            a.color_frame as author_color,
            acs.status_id as author_status_id,
            ast.status as author_status_name
        FROM ideas i
        LEFT JOIN commercial_types ct ON i.commercial_type_id = ct.id
        LEFT JOIN public_types pt ON i.public_type_id = pt.id
        LEFT JOIN actors a ON i.author_id = a.id
        LEFT JOIN actor_current_statuses acs ON a.id = acs.actor_id
        LEFT JOIN actor_statuses ast ON acs.status_id = ast.id
        WHERE i.id = :id AND i.deleted_at IS NULL
    ");
    $stmt->execute([':id' => $idea_id]);
    $idea = $stmt->fetch(PDO::FETCH_ASSOC);
    
    if (!$idea) {
        echo json_encode(['success' => false, 'message' => 'Идея не найдена']);
        exit();
    }
    
    // Получаем направления идеи
    $dirStmt = $pdo->prepare("
        SELECT d.id, d.name, d.category
        FROM directions d
        JOIN entity_links el ON el.target_entity_type_id = (SELECT id FROM entity_types WHERE code = 'direction')
            AND el.target_entity_id = d.id
        WHERE el.source_entity_type_id = (SELECT id FROM entity_types WHERE code = 'idea')
          AND el.source_entity_id = :id
          AND el.link_type_id = (SELECT id FROM link_types WHERE code = 'direction')
          AND el.deleted_at IS NULL
    ");
    $dirStmt->execute([':id' => $idea_id]);
    $directions = $dirStmt->fetchAll(PDO::FETCH_ASSOC);
    
    // Определяем доступность закрытой части
    $can_access_closed = ($current_user_id == $idea['author_id']) || $has_contract;
    
    echo json_encode([
        'success' => true,
        'data' => $idea,
        'directions' => $directions,
        'can_access_closed' => $can_access_closed,
        'current_user_id' => $current_user_id
    ], JSON_UNESCAPED_UNICODE);
    
} catch (Exception $e) {
    http_response_code(400);
    echo json_encode([
        'success' => false,
        'message' => $e->getMessage()
    ], JSON_UNESCAPED_UNICODE);
}