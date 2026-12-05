<?php
// api/v1/resources/venues.php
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
        $limit = isset($_GET['limit']) ? (int)$_GET['limit'] : 50;
        $offset = isset($_GET['offset']) ? (int)$_GET['offset'] : 0;
        $search = $_GET['search'] ?? '';
        $type = $_GET['type'] ?? '';
        $location = $_GET['location'] ?? '';
        $keywords = $_GET['keywords'] ?? '';
        
        $sql = "
            SELECT 
                v.id,
                v.venue_uuid as uuid,
                v.title,
                v.full_title,
                v.description,
                v.address,
                v.capacity,
                v.area_sqm,
                v.locality_id,
                l.name_ru as locality_name,
                vt.type as venue_type,
                a.id as owner_id,
                a.nickname as owner_nickname,
                a.actor_type_id as owner_type,
                a.color_frame as owner_color,
                acs.status_id as owner_status_id,
                ast.status as owner_status_name,
                ST_AsText(v.geom) as geometry,
                v.created_at,
                v.updated_at
            FROM venues v
            LEFT JOIN localities l ON v.locality_id = l.id
            LEFT JOIN venue_types vt ON v.venue_type_id = vt.id
            LEFT JOIN actors a ON v.created_by = a.id
            LEFT JOIN actor_current_statuses acs ON a.id = acs.actor_id
            LEFT JOIN actor_statuses ast ON acs.status_id = ast.id
            WHERE v.deleted_at IS NULL
        ";
        
        $params = [];
        
        if (!empty($search)) {
            $sql .= " AND v.title ILIKE :search";
            $params[':search'] = '%' . $search . '%';
        }
        
        if (!empty($type)) {
            $sql .= " AND vt.type ILIKE :type";
            $params[':type'] = '%' . $type . '%';
        }
        
        if (!empty($location)) {
            $sql .= " AND (l.name_ru ILIKE :location OR v.address ILIKE :location)";
            $params[':location'] = '%' . $location . '%';
        }
        
        if (!empty($keywords)) {
            $sql .= " AND (v.title ILIKE :keywords OR v.description ILIKE :keywords OR :keywords = ANY(v.keywords))";
            $params[':keywords'] = '%' . $keywords . '%';
        }
        
        $sql .= " ORDER BY v.created_at DESC LIMIT :limit OFFSET :offset";
        $params[':limit'] = $limit;
        $params[':offset'] = $offset;
        
        $stmt = $pdo->prepare($sql);
        foreach ($params as $key => $value) {
            $stmt->bindValue($key, $value, is_int($value) ? PDO::PARAM_INT : PDO::PARAM_STR);
        }
        $stmt->execute();
        $venues = $stmt->fetchAll(PDO::FETCH_ASSOC);
        
        $countSql = "SELECT COUNT(*) FROM venues WHERE deleted_at IS NULL";
        $countStmt = $pdo->query($countSql);
        $total = $countStmt->fetchColumn();
        
        echo json_encode([
            'success' => true,
            'data' => $venues,
            'total' => (int)$total,
            'limit' => $limit,
            'offset' => $offset
        ], JSON_UNESCAPED_UNICODE);
        
    } elseif ($method === 'POST' && $current_user_id) {
        $input = json_decode(file_get_contents('php://input'), true);
        
        $title = $input['title'] ?? '';
        $description = $input['description'] ?? '';
        $address = $input['address'] ?? '';
        $venue_type_id = $input['venue_type_id'] ?? null;
        $locality_id = $input['locality_id'] ?? null;
        $capacity = $input['capacity'] ?? null;
        $area_sqm = $input['area_sqm'] ?? null;
        $geometry = $input['geometry'] ?? null;
        
        if (empty($title)) {
            echo json_encode(['success' => false, 'message' => 'Название локации обязательно']);
            exit();
        }
        
        $sql = "
            INSERT INTO venues (
                title, description, address, venue_type_id, locality_id,
                capacity, area_sqm, geom, created_by, updated_by
            ) VALUES (
                :title, :description, :address, :venue_type_id, :locality_id,
                :capacity, :area_sqm, ST_GeomFromText(:geometry, 4326), :created_by, :created_by
            ) RETURNING id, venue_uuid
        ";
        
        $stmt = $pdo->prepare($sql);
        $stmt->execute([
            ':title' => $title,
            ':description' => $description,
            ':address' => $address,
            ':venue_type_id' => $venue_type_id,
            ':locality_id' => $locality_id,
            ':capacity' => $capacity,
            ':area_sqm' => $area_sqm,
            ':geometry' => $geometry,
            ':created_by' => $current_user_id
        ]);
        
        $result = $stmt->fetch(PDO::FETCH_ASSOC);
        
        echo json_encode([
            'success' => true,
            'message' => 'Локация создана',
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