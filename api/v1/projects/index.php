<?php
// api/v1/projects/index.php
require_once __DIR__ . '/../../../config/database.php';
require_once __DIR__ . '/../../../config/cors.php';

header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit();
}

try {
    $pdo = getPDOConnection();
    
    // Получаем параметры
    $limit = isset($_GET['limit']) ? (int)$_GET['limit'] : 50;
    $offset = isset($_GET['offset']) ? (int)$_GET['offset'] : 0;
    $search = $_GET['search'] ?? '';
    $direction = $_GET['direction'] ?? '';
    
    // Базовый SQL запрос
    $sql = "
        SELECT 
            p.id,
            p.project_uuid as uuid,
            p.title,
            p.full_title,
            p.description,
            p.start_date,
            p.end_date,
            p.project_status_id,
            ps.status as project_status,
            p.direction_id,
            d.name as direction_name,
            d.category as direction_category,
            p.locality_id,
            l.name_ru as locality_name,
            p.author_id,
            a.nickname as author_nickname,
            p.director_id,
            dir.nickname as director_nickname,
            p.created_at,
            p.updated_at
        FROM projects p
        LEFT JOIN project_statuses ps ON p.project_status_id = ps.id
        LEFT JOIN directions d ON p.direction_id = d.id
        LEFT JOIN localities l ON p.locality_id = l.id
        LEFT JOIN actors a ON p.author_id = a.id
        LEFT JOIN actors dir ON p.director_id = dir.id
        WHERE p.deleted_at IS NULL
    ";
    
    $params = [];
    
    if (!empty($search)) {
        $sql .= " AND (p.title ILIKE :search OR p.full_title ILIKE :search)";
        $params[':search'] = '%' . $search . '%';
    }
    
    if (!empty($direction)) {
        $sql .= " AND d.name ILIKE :direction";
        $params[':direction'] = '%' . $direction . '%';
    }
    
    $sql .= " ORDER BY p.created_at DESC LIMIT :limit OFFSET :offset";
    $params[':limit'] = $limit;
    $params[':offset'] = $offset;
    
    $stmt = $pdo->prepare($sql);
    foreach ($params as $key => $value) {
        $stmt->bindValue($key, $value, is_int($value) ? PDO::PARAM_INT : PDO::PARAM_STR);
    }
    $stmt->execute();
    $projects = $stmt->fetchAll(PDO::FETCH_ASSOC);
    
    // Получаем общее количество
    $countSql = "SELECT COUNT(*) FROM projects WHERE deleted_at IS NULL";
    $countStmt = $pdo->prepare($countSql);
    $countStmt->execute();
    $total = $countStmt->fetchColumn();
    
    echo json_encode([
        'success' => true,
        'data' => $projects,
        'total' => (int)$total,
        'limit' => $limit,
        'offset' => $offset
    ], JSON_UNESCAPED_UNICODE);
    
} catch (Exception $e) {
    http_response_code(400);
    echo json_encode([
        'success' => false,
        'message' => $e->getMessage()
    ], JSON_UNESCAPED_UNICODE);
}