<?php
// api/v1/resources/matresources.php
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
    $method = $_SERVER['REQUEST_METHOD'];
    
    // Получаем токен для авторизации
    $headers = getallheaders();
    $token = null;
    $current_user_id = null;
    
    if (isset($headers['Authorization'])) {
        if (preg_match('/Bearer\s+(\S+)/', $headers['Authorization'], $matches)) {
            $token = $matches[1];
            try {
                $decoded = JWT::decode($token);
                $current_user_id = $decoded->user_id;
            } catch (Exception $e) {}
        }
    }
    
    if ($method === 'GET') {
        // Получаем параметры
        $limit = isset($_GET['limit']) ? (int)$_GET['limit'] : 50;
        $offset = isset($_GET['offset']) ? (int)$_GET['offset'] : 0;
        $search = $_GET['search'] ?? '';
        $type = $_GET['type'] ?? '';
        $location = $_GET['location'] ?? '';
        $keywords = $_GET['keywords'] ?? '';
        
        $sql = "
            SELECT 
                m.id,
                m.resource_uuid as uuid,
                m.title,
                m.description,
                m.status,
                m.quantity,
                m.unit,
                m.locality_id,
                l.name_ru as locality_name,
                mt.category,
                mt.sub_category,
                mt.type as resource_type,
                a.id as owner_id,
                a.nickname as owner_nickname,
                a.actor_type_id as owner_type,
                a.color_frame as owner_color,
                acs.status_id as owner_status_id,
                ast.status as owner_status_name,
                m.created_at,
                m.updated_at
            FROM matresources m
            LEFT JOIN localities l ON m.locality_id = l.id
            LEFT JOIN matresource_types mt ON m.matresource_type_id = mt.id
            LEFT JOIN actors a ON m.created_by = a.id
            LEFT JOIN actor_current_statuses acs ON a.id = acs.actor_id
            LEFT JOIN actor_statuses ast ON acs.status_id = ast.id
            WHERE m.deleted_at IS NULL
        ";
        
        $params = [];
        
        if (!empty($search)) {
            $sql .= " AND m.title ILIKE :search";
            $params[':search'] = '%' . $search . '%';
        }
        
        if (!empty($type)) {
            $sql .= " AND (mt.category ILIKE :type OR mt.sub_category ILIKE :type OR mt.type ILIKE :type)";
            $params[':type'] = '%' . $type . '%';
        }
        
        if (!empty($location)) {
            $sql .= " AND l.name_ru ILIKE :location";
            $params[':location'] = '%' . $location . '%';
        }
        
        if (!empty($keywords)) {
            $sql .= " AND (m.title ILIKE :keywords OR m.description ILIKE :keywords OR :keywords = ANY(m.keywords))";
            $params[':keywords'] = '%' . $keywords . '%';
        }
        
        $sql .= " ORDER BY m.created_at DESC LIMIT :limit OFFSET :offset";
        $params[':limit'] = $limit;
        $params[':offset'] = $offset;
        
        $stmt = $pdo->prepare($sql);
        foreach ($params as $key => $value) {
            $stmt->bindValue($key, $value, is_int($value) ? PDO::PARAM_INT : PDO::PARAM_STR);
        }
        $stmt->execute();
        $resources = $stmt->fetchAll(PDO::FETCH_ASSOC);
        
        // Получаем общее количество
        $countSql = "SELECT COUNT(*) FROM matresources WHERE deleted_at IS NULL";
        $countStmt = $pdo->query($countSql);
        $total = $countStmt->fetchColumn();
        
        echo json_encode([
            'success' => true,
            'data' => $resources,
            'total' => (int)$total,
            'limit' => $limit,
            'offset' => $offset
        ], JSON_UNESCAPED_UNICODE);
        
    } elseif ($method === 'POST' && $current_user_id) {
        // Создание нового материального ресурса
        $input = json_decode(file_get_contents('php://input'), true);
        
        $title = $input['title'] ?? '';
        $description = $input['description'] ?? '';
        $matresource_type_id = $input['matresource_type_id'] ?? null;
        $locality_id = $input['locality_id'] ?? null;
        $quantity = $input['quantity'] ?? 1;
        $unit = $input['unit'] ?? 'шт.';
        $keywords = $input['keywords'] ?? [];
        
        if (empty($title)) {
            echo json_encode(['success' => false, 'message' => 'Название ресурса обязательно']);
            exit();
        }
        
        $stmt = $pdo->prepare("
            INSERT INTO matresources (
                title, description, matresource_type_id, locality_id,
                quantity, unit, keywords, status, created_by, updated_by
            ) VALUES (
                :title, :description, :matresource_type_id, :locality_id,
                :quantity, :unit, :keywords, 'available', :created_by, :created_by
            ) RETURNING id, resource_uuid
        ");
        
        $stmt->execute([
            ':title' => $title,
            ':description' => $description,
            ':matresource_type_id' => $matresource_type_id,
            ':locality_id' => $locality_id,
            ':quantity' => $quantity,
            ':unit' => $unit,
            ':keywords' => '{' . implode(',', $keywords) . '}',
            ':created_by' => $current_user_id
        ]);
        
        $result = $stmt->fetch(PDO::FETCH_ASSOC);
        
        echo json_encode([
            'success' => true,
            'message' => 'Ресурс создан',
            'data' => $result
        ], JSON_UNESCAPED_UNICODE);
        
    } else {
        http_response_code(405);
        echo json_encode(['success' => false, 'message' => 'Method not allowed']);
    }
    
} catch (Exception $e) {
    http_response_code(400);
    echo json_encode([
        'success' => false,
        'message' => $e->getMessage()
    ], JSON_UNESCAPED_UNICODE);
}