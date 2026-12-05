<?php
// api/v1/ideas/projects.php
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
    
    $stmt = $pdo->prepare("
        SELECT 
            p.id,
            p.project_uuid,
            p.title,
            p.project_status_id,
            ps.status as project_status,
            p.created_at
        FROM projects p
        JOIN entity_links el ON el.target_entity_type_id = (SELECT id FROM entity_types WHERE code = 'project')
            AND el.target_entity_id = p.id
        WHERE el.source_entity_type_id = (SELECT id FROM entity_types WHERE code = 'idea')
          AND el.source_entity_id = :idea_id
          AND el.link_type_id = (SELECT id FROM link_types WHERE code = 'project_based_on_idea')
          AND el.deleted_at IS NULL
          AND p.deleted_at IS NULL
        ORDER BY p.created_at DESC
    ");
    $stmt->execute([':idea_id' => $idea_id]);
    $projects = $stmt->fetchAll(PDO::FETCH_ASSOC);
    
    echo json_encode([
        'success' => true,
        'data' => $projects
    ], JSON_UNESCAPED_UNICODE);
    
} catch (Exception $e) {
    http_response_code(400);
    echo json_encode([
        'success' => false,
        'message' => $e->getMessage()
    ], JSON_UNESCAPED_UNICODE);
}