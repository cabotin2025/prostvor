<?php
// api/v1/resources/finresources.php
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
        $amount_from = isset($_GET['amount_from']) ? (float)$_GET['amount_from'] : 0;
        $amount_to = isset($_GET['amount_to']) ? (float)$_GET['amount_to'] : PHP_FLOAT_MAX;
        $type = $_GET['type'] ?? '';
        $location = $_GET['location'] ?? '';
        $keywords = $_GET['keywords'] ?? '';
        
        $sql = "
            SELECT 
                f.id,
                f.resource_uuid as uuid,
                f.title,
                f.description,
                f.amount,
                f.availability_start_date,
                f.availability_end_date,
                f.is_recurring,
                f.conditions,
                f.locality_id,
                l.name_ru as locality_name,
                ST_AsText(f.geom) as geometry,
                ft.type as resource_type,
                fs.name_ru as funding_source,
                c.code as currency_code,
                a.id as owner_id,
                a.nickname as owner_nickname,
                a.actor_type_id as owner_type,
                a.color_frame as owner_color,
                acs.status_id as owner_status_id,
                ast.status as owner_status_name,
                f.keywords,
                f.created_at,
                f.updated_at
            FROM finresources f
            LEFT JOIN localities l ON f.locality_id = l.id
            LEFT JOIN finresource_types ft ON f.finresource_type_id = ft.id
            LEFT JOIN funding_sources fs ON f.funding_source_id = fs.id
            LEFT JOIN currency c ON f.currency_id = c.id
            LEFT JOIN actors a ON f.created_by = a.id
            LEFT JOIN actor_current_statuses acs ON a.id = acs.actor_id
            LEFT JOIN actor_statuses ast ON acs.status_id = ast.id
            WHERE f.deleted_at IS NULL
              AND (f.amount IS NULL OR f.amount BETWEEN :amount_from AND :amount_to)
        ";
        
        $params = [
            ':amount_from' => $amount_from,
            ':amount_to' => $amount_to
        ];
        
        if (!empty($type)) {
            $sql .= " AND ft.type ILIKE :type";
            $params[':type'] = '%' . $type . '%';
        }
        
        if (!empty($location)) {
            $sql .= " AND l.name_ru ILIKE :location";
            $params[':location'] = '%' . $location . '%';
        }
        
        if (!empty($keywords)) {
            $sql .= " AND (f.title ILIKE :keywords OR f.description ILIKE :keywords OR f.conditions ILIKE :keywords OR :keywords = ANY(f.keywords))";
            $params[':keywords'] = '%' . $keywords . '%';
        }
        
        $sql .= " ORDER BY f.created_at DESC LIMIT :limit OFFSET :offset";
        $params[':limit'] = $limit;
        $params[':offset'] = $offset;
        
        $stmt = $pdo->prepare($sql);
        foreach ($params as $key => $value) {
            $stmt->bindValue($key, $value, is_int($value) ? PDO::PARAM_INT : PDO::PARAM_STR);
        }
        $stmt->execute();
        $resources = $stmt->fetchAll(PDO::FETCH_ASSOC);
        
        $countSql = "SELECT COUNT(*) FROM finresources WHERE deleted_at IS NULL";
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
        $input = json_decode(file_get_contents('php://input'), true);
        
        $title = $input['title'] ?? '';
        $description = $input['description'] ?? '';
        $amount = $input['amount'] ?? null;
        $finresource_type_id = $input['finresource_type_id'] ?? null;
        $funding_source_id = $input['funding_source_id'] ?? null;
        $locality_id = $input['locality_id'] ?? null;
        $longitude = $input['longitude'] ?? null;
        $latitude = $input['latitude'] ?? null;
        $conditions = $input['conditions'] ?? '';
        $keywords = $input['keywords'] ?? [];
        
        if (empty($title)) {
            echo json_encode(['success' => false, 'message' => 'Название ресурса обязательно']);
            exit();
        }
        
        $geomSql = "";
        $geomParams = [];
        if ($longitude && $latitude) {
            $geomSql = ", geom = ST_SetSRID(ST_MakePoint(:longitude, :latitude), 4326)";
            $geomParams[':longitude'] = $longitude;
            $geomParams[':latitude'] = $latitude;
        }
        
        $stmt = $pdo->prepare("
            INSERT INTO finresources (
                title, description, amount, finresource_type_id, funding_source_id,
                locality_id, conditions, keywords, created_by, updated_by
                $geomSql
            ) VALUES (
                :title, :description, :amount, :finresource_type_id, :funding_source_id,
                :locality_id, :conditions, :keywords, :created_by, :created_by
                " . ($geomSql ? ", :longitude, :latitude" : "") . "
            ) RETURNING id, resource_uuid
        ");
        
        $params = [
            ':title' => $title,
            ':description' => $description,
            ':amount' => $amount,
            ':finresource_type_id' => $finresource_type_id,
            ':funding_source_id' => $funding_source_id,
            ':locality_id' => $locality_id,
            ':conditions' => $conditions,
            ':keywords' => '{' . implode(',', $keywords) . '}',
            ':created_by' => $current_user_id
        ];
        
        if ($geomSql) {
            $params = array_merge($params, $geomParams);
        }
        
        $stmt->execute($params);
        $result = $stmt->fetch(PDO::FETCH_ASSOC);
        
        echo json_encode([
            'success' => true,
            'message' => 'Финансовый ресурс создан',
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